import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Quality tier of a cached rendered PDF page image.
enum PdfRenderTier {
  /// Fast low-resolution preview for instant feedback while scrolling/curling.
  thumbnail,

  /// Crisp DPR-aware display render for resting pages.
  display,

  /// Higher-resolution render requested while zoomed in.
  zoomed,
}

/// Unique key identifying a rendered bitmap in [PdfPageCache].
@immutable
class PdfCacheKey {
  /// Creates a [PdfCacheKey].
  const PdfCacheKey({
    required this.pageNumber,
    required this.tier,
    required this.targetWidth,
  });

  /// 1-based page number.
  final int pageNumber;

  /// Quality tier.
  final PdfRenderTier tier;

  /// Bucketed pixel width (rounded to reduce thrashing during resize/zoom).
  final int targetWidth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PdfCacheKey &&
          other.pageNumber == pageNumber &&
          other.tier == tier &&
          other.targetWidth == targetWidth;

  @override
  int get hashCode => Object.hash(pageNumber, tier, targetWidth);

  @override
  String toString() => 'PdfCacheKey(p$pageNumber, $tier, ${targetWidth}px)';
}

/// Reference-counted wrapper around a decoded [ui.Image].
///
/// Prevents mid-frame "Image has been disposed" crashes during page-curl and
/// zoom animations by deferring disposal until all active holders call
/// [release].
class CachedPageImage {
  CachedPageImage._({
    required this.key,
    required this.image,
    required this.byteSize,
    required void Function(CachedPageImage entry) onZeroRefs,
  }) : _onZeroRefs = onZeroRefs;

  /// Key identifying this cached entry.
  final PdfCacheKey key;

  /// Decoded GPU/raster image.
  final ui.Image image;

  /// Approximate uncompressed RGBA memory footprint in bytes.
  final int byteSize;

  final void Function(CachedPageImage entry) _onZeroRefs;
  int _refCount = 0;
  bool _evicted = false;
  bool _disposed = false;

  /// Whether the image is still valid to paint.
  bool get isValid => !_disposed;

  /// Current active retain count.
  @visibleForTesting
  int get refCount => _refCount;

  /// Increments the retain count while a painter or widget holds this image.
  void retain() {
    assert(!_disposed, 'Cannot retain a disposed CachedPageImage.');
    _refCount++;
  }

  /// Decrements the retain count and disposes the image if evicted and unused.
  void release() {
    if (_disposed) return;
    _refCount--;
    assert(_refCount >= 0, 'CachedPageImage refCount dropped below zero.');
    if (_refCount <= 0 && _evicted) {
      _disposeNow();
    }
  }

  void _markEvicted() {
    _evicted = true;
    if (_refCount <= 0) {
      _disposeNow();
    }
  }

  void _disposeNow() {
    if (_disposed) return;
    _disposed = true;
    image.dispose();
    _onZeroRefs(this);
  }
}

/// Byte-budgeted, reference-counted LRU cache for decoded PDF page bitmaps.
///
/// Unlike naive page-count caches, [PdfPageCache] accounts for actual image
/// pixel memory (`width * height * 4` bytes) and never disposes a [ui.Image]
/// while a curl animation or widget still holds a reference to it.
class PdfPageCache {
  /// Creates a [PdfPageCache] capped at [maxMemoryBytes].
  PdfPageCache({required this.maxMemoryBytes}) : assert(maxMemoryBytes > 0);

  /// Maximum RAM budget in bytes for actively resident entries.
  final int maxMemoryBytes;

  final LinkedHashMap<PdfCacheKey, CachedPageImage> _entries =
      LinkedHashMap<PdfCacheKey, CachedPageImage>();
  final Set<CachedPageImage> _deferredDisposals = <CachedPageImage>{};

  int _usedBytes = 0;
  int _deferredBytes = 0;
  bool _disposed = false;

  /// Bytes currently occupied by resident cache entries.
  int get usedBytes => _usedBytes;

  /// Bytes occupied by evicted entries still held by active painters.
  int get deferredBytes => _deferredBytes;

  /// Number of entries currently resident in the cache.
  int get length => _entries.length;

  /// Looks up an exact [key] and promotes it to most-recently-used.
  CachedPageImage? get(PdfCacheKey key) {
    if (_disposed) return null;
    final entry = _entries.remove(key);
    if (entry == null || !entry.isValid) return null;
    _entries[key] = entry;
    return entry;
  }

  /// Returns the best available cached bitmap for [pageNumber], preferring
  /// sharper tiers when [preferHighRes] is true.
  CachedPageImage? getBestForPage(int pageNumber, {bool preferHighRes = true}) {
    if (_disposed) return null;
    CachedPageImage? best;
    for (final entry in _entries.values) {
      if (entry.key.pageNumber != pageNumber || !entry.isValid) continue;
      if (best == null) {
        best = entry;
        continue;
      }
      final currentW = entry.image.width;
      final bestW = best.image.width;
      if (preferHighRes ? currentW > bestW : currentW < bestW) {
        best = entry;
      }
    }
    if (best != null) {
      // Promote MRU position.
      _entries.remove(best.key);
      _entries[best.key] = best;
    }
    return best;
  }

  /// Returns the best cached entry for [pageNumber] whose tier matches [tier].
  CachedPageImage? getForPageAndTier(int pageNumber, PdfRenderTier tier) {
    if (_disposed) return null;
    CachedPageImage? best;
    for (final entry in _entries.values) {
      if (entry.key.pageNumber != pageNumber ||
          entry.key.tier != tier ||
          !entry.isValid) {
        continue;
      }
      if (best == null || entry.image.width > best.image.width) {
        best = entry;
      }
    }
    return best;
  }

  /// Stores [image] under [key] and evicts least-recently-used entries until
  /// within [maxMemoryBytes].
  ///
  /// If the cache is already disposed, [image] is disposed immediately.
  CachedPageImage put(PdfCacheKey key, ui.Image image) {
    final byteSize = image.width * image.height * 4;
    if (_disposed) {
      image.dispose();
      throw StateError('PdfPageCache is disposed.');
    }

    final existing = _entries.remove(key);
    if (existing != null) {
      _usedBytes -= existing.byteSize;
      _evictEntry(existing);
    }

    final entry = CachedPageImage._(
      key: key,
      image: image,
      byteSize: byteSize,
      onZeroRefs: (e) {
        if (_deferredDisposals.remove(e)) {
          _deferredBytes -= e.byteSize;
        }
      },
    );
    _entries[key] = entry;
    _usedBytes += byteSize;
    _trim();
    return entry;
  }

  /// Removes all entries from the cache.
  ///
  /// Entries still retained by active animations will be disposed as soon as
  /// their holders release them.
  void clear() {
    final oldEntries = _entries.values.toList(growable: false);
    _entries.clear();
    _usedBytes = 0;
    for (final entry in oldEntries) {
      _evictEntry(entry);
    }
  }

  /// Disposes the cache permanently and evicts all resident bitmaps.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    clear();
  }

  void _trim() {
    while (_usedBytes > maxMemoryBytes && _entries.length > 1) {
      final oldestKey = _entries.keys.first;
      final oldest = _entries.remove(oldestKey);
      if (oldest == null) break;
      _usedBytes -= oldest.byteSize;
      _evictEntry(oldest);
    }
  }

  void _evictEntry(CachedPageImage entry) {
    if (entry.refCount > 0) {
      _deferredDisposals.add(entry);
      _deferredBytes += entry.byteSize;
    }
    entry._markEvicted();
  }
}
