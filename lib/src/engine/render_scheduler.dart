import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'pdf_document_adapter.dart';
import 'pdf_page_cache.dart';
import 'pdf_page_models.dart';

/// Priority levels for [PdfRenderScheduler] jobs. Higher values run first.
abstract final class PdfRenderPriority {
  /// Currently visible resting pages (highest priority).
  static const int visible = 100;

  /// Zoomed-in visible pages.
  static const int zoomed = 95;

  /// Visible page thumbnails.
  static const int visibleThumbnail = 85;

  /// Immediately adjacent spread pages for smooth flips.
  static const int adjacent = 60;

  /// Nearby preloaded thumbnails.
  static const int preloadThumbnail = 30;

  /// Filmstrip scrubber thumbnails.
  static const int filmstrip = 20;
}

class _ScheduledRenderJob {
  _ScheduledRenderJob({
    required this.key,
    required this.width,
    required this.height,
    required this.priority,
    required this.backgroundColor,
    required this.completer,
    required this.token,
  });

  final PdfCacheKey key;
  final int width;
  final int height;
  int priority;
  final ui.Color backgroundColor;
  final Completer<CachedPageImage?> completer;
  final PaperRenderToken token;
}

/// Coordinates concurrent PDF page rendering with priority ordering,
/// de-duplication, cancellation, and caching.
class PdfRenderScheduler extends ChangeNotifier {
  /// Creates a [PdfRenderScheduler] backed by [adapter] and [cache].
  PdfRenderScheduler({
    required this.adapter,
    required this.cache,
    this.maxConcurrentRenders = 2,
  }) : assert(maxConcurrentRenders >= 1);

  /// Document adapter performing rasterization.
  final PdfDocumentAdapter adapter;

  /// Reference-counted bitmap cache.
  final PdfPageCache cache;

  /// Maximum simultaneous render invocations allowed.
  final int maxConcurrentRenders;

  final List<_ScheduledRenderJob> _queue = <_ScheduledRenderJob>[];
  final Map<PdfCacheKey, _ScheduledRenderJob> _inFlight =
      <PdfCacheKey, _ScheduledRenderJob>{};
  final Map<PdfCacheKey, _ScheduledRenderJob> _queuedByKey =
      <PdfCacheKey, _ScheduledRenderJob>{};

  int _activeCount = 0;
  bool _disposed = false;

  /// Number of pending jobs waiting in the queue.
  @visibleForTesting
  int get queuedCount => _queue.length;

  /// Number of jobs currently executing.
  @visibleForTesting
  int get activeCount => _activeCount;

  /// Buckets a requested pixel width to reduce cache churn during tiny resizes.
  static int bucketWidth(
    double rawWidth, {
    int minWidth = 64,
    int maxWidth = 2400,
  }) {
    final clamped = rawWidth.clamp(minWidth.toDouble(), maxWidth.toDouble());
    if (clamped <= 360) {
      return ((clamped / 32).ceil() * 32).clamp(minWidth, maxWidth);
    }
    if (clamped <= 1024) {
      return ((clamped / 64).ceil() * 64).clamp(minWidth, maxWidth);
    }
    return ((clamped / 128).ceil() * 128).clamp(minWidth, maxWidth);
  }

  /// Requests a rendered image for [pageNumber] (1-based).
  ///
  /// Returns immediately from [cache] when available. Duplicate concurrent
  /// requests for the same [PdfCacheKey] share a single render job and boost
  /// its priority if needed.
  Future<CachedPageImage?> request({
    required int pageNumber,
    required int targetWidth,
    required PdfRenderTier tier,
    required int priority,
    ui.Color backgroundColor = const ui.Color(0xFFFFFFFF),
  }) {
    if (_disposed || adapter.isDisposed) return Future.value();
    if (pageNumber < 1 || pageNumber > adapter.pageCount) {
      return Future.value();
    }

    final safeWidth = bucketWidth(targetWidth.toDouble(), maxWidth: 4096);
    final info = adapter.pages[pageNumber - 1];
    final safeHeight = (safeWidth / info.aspectRatio).round().clamp(1, 8192);
    final key = PdfCacheKey(
      pageNumber: pageNumber,
      tier: tier,
      targetWidth: safeWidth,
    );

    final cached = cache.get(key);
    if (cached != null) return Future.value(cached);

    final inFlight = _inFlight[key];
    if (inFlight != null) return inFlight.completer.future;

    final existing = _queuedByKey[key];
    if (existing != null) {
      if (priority > existing.priority) {
        existing.priority = priority;
        _sortQueue();
      }
      return existing.completer.future;
    }

    final job = _ScheduledRenderJob(
      key: key,
      width: safeWidth,
      height: safeHeight,
      priority: priority,
      backgroundColor: backgroundColor,
      completer: Completer<CachedPageImage?>(),
      token: PaperRenderToken(),
    );
    _queue.add(job);
    _queuedByKey[key] = job;
    _sortQueue();
    _pump();
    return job.completer.future;
  }

  /// Cancels queued and in-flight jobs outside [keepPages] so rapid scrubbing
  /// never wastes CPU or memory on stale pages.
  void cancelOutside(Set<int> keepPages) {
    _queue.removeWhere((job) {
      if (!keepPages.contains(job.key.pageNumber)) {
        _queuedByKey.remove(job.key);
        job.token.cancel();
        if (!job.completer.isCompleted) {
          job.completer.complete(null);
        }
        return true;
      }
      return false;
    });

    for (final job in _inFlight.values.toList(growable: false)) {
      if (!keepPages.contains(job.key.pageNumber) &&
          job.key.tier != PdfRenderTier.thumbnail) {
        job.token.cancel();
      }
    }
  }

  /// Cancels all queued and active render jobs.
  void cancelAll() {
    for (final job in _queue) {
      job.token.cancel();
      if (!job.completer.isCompleted) {
        job.completer.complete(null);
      }
    }
    _queue.clear();
    _queuedByKey.clear();
    for (final job in _inFlight.values) {
      job.token.cancel();
    }
  }

  void _sortQueue() {
    _queue.sort((a, b) => b.priority.compareTo(a.priority));
  }

  void _pump() {
    while (!_disposed &&
        _activeCount < maxConcurrentRenders &&
        _queue.isNotEmpty) {
      final job = _queue.removeAt(0);
      _queuedByKey.remove(job.key);
      if (job.token.isCanceled) {
        if (!job.completer.isCompleted) {
          job.completer.complete(null);
        }
        continue;
      }
      _activeCount++;
      _inFlight[job.key] = job;
      unawaited(_execute(job));
    }
  }

  Future<void> _execute(_ScheduledRenderJob job) async {
    CachedPageImage? result;
    try {
      final image = await adapter.renderPage(
        pageNumber: job.key.pageNumber,
        width: job.width,
        height: job.height,
        backgroundColor: job.backgroundColor,
        cancellationToken: job.token,
      );
      if (image == null) {
        result = null;
      } else if (_disposed || adapter.isDisposed || job.token.isCanceled) {
        image.dispose();
        result = null;
      } else {
        result = cache.put(job.key, image);
        if (!_disposed) {
          notifyListeners();
        }
      }
    } catch (_) {
      result = null;
    } finally {
      _inFlight.remove(job.key);
      _activeCount--;
      if (!job.completer.isCompleted) {
        job.completer.complete(result);
      }
      if (!_disposed) {
        _pump();
      }
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancelAll();
    super.dispose();
  }
}
