import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/book_list_service.dart';
import '../../viewmodels/providers.dart';

/// ブックリスト選択プルダウンとアクション（追加・名前変更・削除）を提供するウィジェット
///
/// Requirements: 10.1, 10.4, 10.5, 10.6, 10.7, 10.9, 12.1（基準3）
class BookListSelector extends ConsumerWidget {
  const BookListSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookLists = ref.watch(bookListsProvider);
    final activeBookListId = ref.watch(activeBookListIdProvider);
    // サムネイル表示状態を監視する（Requirements: 12.1 基準3）
    final thumbnailVisible = ref.watch(thumbnailVisibleProvider);

    // ブックリストが空の場合は何も表示しない
    if (bookLists.isEmpty) {
      return const SizedBox.shrink();
    }

    // activeBookListId がリストに存在しない場合は先頭を使用
    final effectiveId = bookLists.any((bl) => bl.id == activeBookListId)
        ? activeBookListId
        : bookLists.first.id;

    return Row(
      children: [
        Expanded(
          child: DropdownButton<String>(
            value: effectiveId,
            isExpanded: true,
            isDense: true,
            style: const TextStyle(fontSize: 11.0),
            items: bookLists
                .map(
                  (bl) => DropdownMenuItem<String>(
                    value: bl.id,
                    child: Text(
                      bl.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.0),
                    ),
                  ),
                )
                .toList(),
            onChanged: (String? newId) {
              if (newId == null) return;
              ref.read(appStateProvider.notifier).setActiveBookList(newId);
            },
          ),
        ),
        // 追加ボタン
        Tooltip(
          message: 'ブックリストを追加',
          child: IconButton(
            icon: const Icon(Icons.add),
            iconSize: 16.0,
            onPressed: () => _showAddDialog(context, ref),
          ),
        ),
        // 名前変更ボタン
        Tooltip(
          message: 'ブックリスト名を変更',
          child: IconButton(
            icon: const Icon(Icons.edit),
            iconSize: 16.0,
            onPressed: () => _showRenameDialog(context, ref, effectiveId),
          ),
        ),
        // 削除ボタン
        Tooltip(
          message: 'ブックリストを削除',
          child: IconButton(
            icon: const Icon(Icons.delete),
            iconSize: 16.0,
            onPressed: () =>
                _showDeleteDialog(context, ref, effectiveId, bookLists),
          ),
        ),
        // サムネイル表示トグルボタン（Requirements: 12.1 基準3）
        Tooltip(
          message: thumbnailVisible ? 'サムネイルを非表示' : 'サムネイルを表示',
          child: IconButton(
            icon: Icon(
              thumbnailVisible ? Icons.image : Icons.image_not_supported,
            ),
            iconSize: 16.0,
            onPressed: () =>
                ref.read(thumbnailVisibleProvider.notifier).toggle(),
          ),
        ),
      ],
    );
  }

  /// 名前入力ダイアログを表示する（追加・名前変更の共通処理）
  ///
  /// [title] ダイアログのタイトル
  /// [initialValue] テキストフィールドの初期値
  /// [onConfirm] OKボタン押下時のコールバック（入力された名前を受け取る）
  Future<void> _showNameInputDialog(
    BuildContext context, {
    required String title,
    String initialValue = '',
    required void Function(String name) onConfirm,
  }) async {
    final controller = TextEditingController(text: initialValue);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setState) {
            return AlertDialog(
              title: Text(title),
              content: TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'ブックリスト名を入力',
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    Navigator.of(dialogContext).pop();
                    onConfirm(value.trim());
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('キャンセル'),
                ),
                TextButton(
                  onPressed: controller.text.trim().isEmpty
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                          onConfirm(controller.text.trim());
                        },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  /// ブックリスト追加ダイアログを表示する
  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    await _showNameInputDialog(
      context,
      title: 'ブックリストを追加',
      onConfirm: (name) {
        ref.read(appStateProvider.notifier).addBookList(name);
      },
    );
  }

  /// ブックリスト名前変更ダイアログを表示する
  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    String bookListId,
  ) async {
    final bookLists = ref.read(bookListsProvider);
    final currentName = bookLists
        .where((bl) => bl.id == bookListId)
        .map((bl) => bl.name)
        .firstOrNull ?? '';

    await _showNameInputDialog(
      context,
      title: 'ブックリスト名を変更',
      initialValue: currentName,
      onConfirm: (name) {
        ref.read(appStateProvider.notifier).renameBookList(bookListId, name);
      },
    );
  }

  /// ブックリスト削除確認ダイアログを表示する
  Future<void> _showDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    String bookListId,
    List bookLists,
  ) async {
    // 最後の1件は削除不可
    if (!BookListService.canDeleteBookList(bookLists.cast())) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('最後のブックリストは削除できません'),
          ),
        );
      }
      return;
    }

    final targetName = bookLists
        .cast()
        .where((bl) => bl.id == bookListId)
        .map((bl) => bl.name)
        .firstOrNull ?? '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('ブックリストを削除'),
          content: Text('「$targetName」を削除しますか？\nこの操作は元に戻せません。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('キャンセル'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                ref
                    .read(appStateProvider.notifier)
                    .removeBookList(bookListId);
              },
              child: const Text('削除'),
            ),
          ],
        );
      },
    );
  }
}
