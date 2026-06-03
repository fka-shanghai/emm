import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/models/book.dart';
import '../domain/services/book_validator.dart';
import '../viewmodels/providers.dart';

/// ウィンドウ全体をドロップゾーンとしてラップするウィジェット
///
/// - `desktop_drop` の `DropTarget` を使ってドラッグ＆ドロップを受け付ける
/// - `BookValidator` でフォルダ/ZIP/非対応を分類する
/// - 非対応ファイルはスナックバーで「対応していないファイル形式です」を3秒表示する
/// - 重複パスは既存ブックを選択状態にする
/// - 有効なブックを `AppStateNotifier.addBook` で追加し、選択状態にする
/// - ドラッグ中はオーバーレイでハイライト表示する
///
/// Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6
class DropZone extends ConsumerStatefulWidget {
  const DropZone({
    super.key,
    required this.child,
  });

  /// ドロップゾーン内に表示する子ウィジェット
  final Widget child;

  @override
  ConsumerState<DropZone> createState() => _DropZoneState();
}

class _DropZoneState extends ConsumerState<DropZone> {
  static const _uuid = Uuid();

  /// ドラッグ中かどうかのフラグ（ハイライト表示に使用）
  bool _isDragging = false;

  /// ドラッグ開始時にハイライトを表示する
  void _onDragEntered(DropEventDetails details) {
    setState(() {
      _isDragging = true;
    });
  }

  /// ドラッグ終了時にハイライトを非表示にする
  void _onDragExited(DropEventDetails details) {
    setState(() {
      _isDragging = false;
    });
  }

  /// ドロップされたファイルを処理する
  Future<void> _onDrop(DropDoneDetails details) async {
    setState(() {
      _isDragging = false;
    });

    final paths = details.files.map((f) => f.path).toList();
    if (paths.isEmpty) return;

    bool hasInvalid = false;

    for (final path in paths) {
      final result = BookValidator.validate(path);

      switch (result) {
        case ValidBook(:final type):
          await _handleValidBook(path, type);
        case InvalidBook():
          hasInvalid = true;
      }
    }

    // 非対応ファイルがあった場合はスナックバーを表示する
    if (hasInvalid && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('対応していないファイル形式です'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  /// 有効なブックを処理する（重複チェック → 追加 or 選択）
  Future<void> _handleValidBook(String path, BookType type) async {
    final activeBookList = ref.read(activeBookListProvider);
    if (activeBookList == null) return;

    // 重複チェック: 同じパスのブックが既に存在する場合は選択状態にして終了
    final existing =
        activeBookList.books.where((b) => b.path == path).firstOrNull;
    if (existing != null) {
      ref.read(selectedBookIdProvider.notifier).select(existing.id);
      return;
    }

    // 新規ブックを生成して追加する
    final displayName = _extractDisplayName(path);
    final book = Book(
      id: _uuid.v4(),
      path: path,
      type: type,
      displayName: displayName,
      addedAt: DateTime.now(),
    );

    await ref.read(appStateProvider.notifier).addBook(activeBookList.id, book);
    ref.read(selectedBookIdProvider.notifier).select(book.id);
  }

  /// パスからファイル名またはフォルダ名を抽出する
  String _extractDisplayName(String path) {
    // Windows/Unix 両対応: 最後のセパレータ以降を取得する
    final normalized = path.replaceAll('\\', '/');
    final parts = normalized.split('/');
    // 末尾が空（末尾スラッシュ）の場合は1つ前を使う
    final name = parts.lastWhere((p) => p.isNotEmpty, orElse: () => path);
    return name;
  }

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragEntered: _onDragEntered,
      onDragExited: _onDragExited,
      onDragDone: _onDrop,
      child: Stack(
        children: [
          widget.child,
          // ドラッグ中のハイライトオーバーレイ
          if (_isDragging)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 3.0,
                    ),
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
