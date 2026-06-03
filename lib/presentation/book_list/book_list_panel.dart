import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/book_meta.dart';
import '../../viewmodels/providers.dart';
import '../book_meta/book_meta_editor_dialog.dart';
import 'book_list_selector.dart';
import 'book_tile.dart';

/// 右ペインのブックリストパネル
///
/// - 上部に `BookListSelector`（プルダウン＋追加・名前変更・削除ボタン）を表示する
/// - 下部にアクティブブックリストのブック一覧を `BookTile` で表示する
/// - ブックタップ時に `selectedBookIdProvider` を更新する
/// - ブック削除時、削除対象が選択中だった場合は `selectedBookIdProvider` を null にクリアする
///
/// Requirements: 10.1, 4.5
class BookListPanel extends ConsumerWidget {
  const BookListPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeBookList = ref.watch(activeBookListProvider);
    final selectedBookId = ref.watch(selectedBookIdProvider);

    return Column(
      children: [
        // ブックリスト選択プルダウン（追加・名前変更・削除ボタン含む）
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: const BookListSelector(),
        ),
        const Divider(height: 1),
        // ブック一覧
        Expanded(
          child: _BookTileList(
            books: activeBookList?.books ?? const [],
            selectedBookId: selectedBookId,
            activeBookListId: activeBookList?.id,
          ),
        ),
      ],
    );
  }
}

/// アクティブブックリストのブック一覧を表示するウィジェット
class _BookTileList extends ConsumerWidget {
  final List books;
  final String? selectedBookId;
  final String? activeBookListId;

  const _BookTileList({
    required this.books,
    required this.selectedBookId,
    required this.activeBookListId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (books.isEmpty) {
      return const Center(
        child: Text(
          'ブックがありません\nファイルをドロップして追加してください',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.builder(
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        final isSelected = book.id == selectedBookId;

        return GestureDetector(
          onTap: () {
            // ブックタップ時に selectedBookIdProvider を更新する
            ref.read(selectedBookIdProvider.notifier).select(book.id);
          },
          onSecondaryTapDown: (details) {
            // 右クリック時にコンテキストメニューを表示する
            _showContextMenu(context, ref, details.globalPosition, book);
          },
          child: Container(
            // 選択中のブックをハイライト表示する
            color: isSelected
                ? Theme.of(
                    context,
                  ).colorScheme.primaryContainer.withValues(alpha: 0.4)
                : null,
            child: BookTile(
              book: book,
              index: index,
              onDelete: () => _onDeleteBook(ref, book.id),
            ),
          ),
        );
      },
    );
  }

  /// ブック削除処理
  ///
  /// 削除対象が現在選択中のブックである場合、selectedBookIdProvider を null にクリアする。
  /// Requirements: 4.5
  void _onDeleteBook(WidgetRef ref, String bookId) {
    if (activeBookListId == null) return;

    // 削除対象が選択中のブックであれば選択をクリアする（Requirement 4.5）
    if (bookId == selectedBookId) {
      ref.read(selectedBookIdProvider.notifier).select(null);
    }

    ref.read(appStateProvider.notifier).removeBook(activeBookListId!, bookId);
  }

  /// 右クリックコンテキストメニューを表示する
  ///
  /// Requirements: 2.1
  void _showContextMenu(
    BuildContext context,
    WidgetRef ref,
    Offset globalPosition,
    dynamic book,
  ) {
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      items: [
        const PopupMenuItem<String>(
          value: 'edit_meta',
          child: Row(
            children: [
              Icon(Icons.edit_note, size: 18),
              SizedBox(width: 8),
              Text('メタ情報を編集'),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == 'edit_meta' && context.mounted) {
        final bookMetaMap = ref.read(bookMetaMapProvider);
        final meta = bookMetaMap[book.id] ?? const BookMeta();
        BookMetaEditorDialog.show(context, book, meta);
      }
    });
  }
}
