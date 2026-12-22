import 'package:flutter/material.dart';

import '../../controller/bookmark_store.dart';
import '../../engine/pdf_page_models.dart';

/// Modal side panel/sheet combining hierarchical Table of Contents (outline)
/// and saved user bookmarks.
class PaperPdfOutlineSheet extends StatelessWidget {
  /// Creates a [PaperPdfOutlineSheet].
  const PaperPdfOutlineSheet({
    super.key,
    required this.outline,
    required this.bookmarkStore,
    required this.currentPage,
    required this.onSelectPage,
  });

  /// Hierarchical PDF outline nodes.
  final List<PaperPdfOutlineItem> outline;

  /// Reactive bookmark store.
  final PaperBookmarkStore bookmarkStore;

  /// Active 1-based page number.
  final int currentPage;

  /// Callback when a user taps an entry.
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.toc_rounded), text: 'Contents'),
                  Tab(icon: Icon(Icons.bookmarks_rounded), text: 'Bookmarks'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildOutlineTab(context),
                    _buildBookmarksTab(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutlineTab(BuildContext context) {
    if (outline.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('This PDF does not include a Table of Contents.'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: outline
          .map(
            (item) => _OutlineTile(
              item: item,
              depth: 0,
              currentPage: currentPage,
              onSelectPage: onSelectPage,
            ),
          )
          .toList(growable: false),
    );
  }

  Widget _buildBookmarksTab(BuildContext context) {
    return ListenableBuilder(
      listenable: bookmarkStore,
      builder: (context, _) {
        final items = bookmarkStore.bookmarks;
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No bookmarks yet. Tap the bookmark icon to save a page.',
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final bookmark = items[index];
            final isCurrent = bookmark.pageNumber == currentPage;
            return ListTile(
              selected: isCurrent,
              leading: const Icon(Icons.bookmark_rounded),
              title: Text(bookmark.label ?? 'Page ${bookmark.pageNumber}'),
              subtitle: bookmark.label != null
                  ? Text('Page ${bookmark.pageNumber}')
                  : null,
              trailing: IconButton(
                tooltip: 'Remove bookmark',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => bookmarkStore.remove(bookmark.pageNumber),
              ),
              onTap: () {
                Navigator.of(context).pop();
                onSelectPage(bookmark.pageNumber);
              },
            );
          },
        );
      },
    );
  }
}

class _OutlineTile extends StatelessWidget {
  const _OutlineTile({
    required this.item,
    required this.depth,
    required this.currentPage,
    required this.onSelectPage,
  });

  final PaperPdfOutlineItem item;
  final int depth;
  final int currentPage;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final indent = 16.0 + depth * 18.0;
    final hasChildren = item.children.isNotEmpty;
    final page = item.pageNumber;
    final isCurrent = page != null && page == currentPage;

    final tile = ListTile(
      selected: isCurrent,
      contentPadding: EdgeInsets.only(left: indent, right: 16),
      dense: depth > 0,
      title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: page != null
          ? Text(
              '$page',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      onTap: page == null
          ? null
          : () {
              Navigator.of(context).pop();
              onSelectPage(page);
            },
    );

    if (!hasChildren) return tile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        for (final child in item.children)
          _OutlineTile(
            item: child,
            depth: depth + 1,
            currentPage: currentPage,
            onSelectPage: onSelectPage,
          ),
      ],
    );
  }
}
