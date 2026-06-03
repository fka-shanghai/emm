import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/toc_entry.dart';

/// 目次エントリを1行で表示するタイル
///
/// - ページ番号（1始まり）と見出しテキストを表示する
/// - 選択時はハイライト表示（背景色変更）する
/// - F2キーでインライン編集モードに切り替える
/// - Enterキーまたはフォーカス移動で編集確定する
/// - Escapeキーで編集をキャンセルし元のテキストに戻す
/// - Deleteキーで目次エントリを削除する
/// - 行インデックスに基づいて奇偶行カラーを適用する
///
/// Requirements: 9.5, 9.6, 9.7, 9.8, 12.1
class TocEntryTile extends StatefulWidget {
  /// 表示対象の目次エントリ
  final TocEntry entry;

  /// リスト内の行インデックス（奇偶行カラー適用に使用）
  final int index;

  /// 選択状態かどうか
  final bool isSelected;

  /// タイルタップ時のコールバック（選択状態にする）
  final VoidCallback onTap;

  /// 編集確定時のコールバック（新しいタイトルを渡す）
  final ValueChanged<String> onEdit;

  /// 削除時のコールバック
  final VoidCallback onDelete;

  const TocEntryTile({
    super.key,
    required this.entry,
    required this.index,
    required this.isSelected,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<TocEntryTile> createState() => _TocEntryTileState();
}

class _TocEntryTileState extends State<TocEntryTile> {
  /// 編集モードかどうか
  bool _isEditing = false;

  /// テキスト編集コントローラー
  late TextEditingController _textController;

  /// フォーカスノード（編集モード時のフォーカス管理）
  late FocusNode _textFocusNode;

  /// タイル全体のフォーカスノード（キーボードイベント受信用）
  late FocusNode _tileFocusNode;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.entry.title);
    _textFocusNode = FocusNode();
    _tileFocusNode = FocusNode();

    // テキストフィールドのフォーカスが外れたとき（フォーカス移動）に編集確定する
    _textFocusNode.addListener(_onTextFocusChanged);
  }

  @override
  void didUpdateWidget(TocEntryTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // エントリが変わった場合はコントローラーのテキストを更新する
    if (oldWidget.entry.title != widget.entry.title && !_isEditing) {
      _textController.text = widget.entry.title;
    }
  }

  @override
  void dispose() {
    _textFocusNode.removeListener(_onTextFocusChanged);
    _textController.dispose();
    _textFocusNode.dispose();
    _tileFocusNode.dispose();
    super.dispose();
  }

  /// テキストフィールドのフォーカス変化を処理する
  ///
  /// フォーカスが外れたとき（フォーカス移動）に編集確定する（Requirements: 9.7）
  void _onTextFocusChanged() {
    if (!_textFocusNode.hasFocus && _isEditing) {
      _confirmEdit();
    }
  }

  /// 編集モードを開始する（Requirements: 9.6）
  void _startEditing() {
    setState(() {
      _isEditing = true;
      _textController.text = widget.entry.title;
      // テキスト全選択状態にする
      _textController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _textController.text.length,
      );
    });
    // 次フレームでフォーカスを移動する
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _textFocusNode.requestFocus();
    });
  }

  /// 編集を確定する（Requirements: 9.7）
  void _confirmEdit() {
    if (!_isEditing) return;
    final newTitle = _textController.text.trim();
    setState(() {
      _isEditing = false;
    });
    // 空文字の場合は元のタイトルに戻す
    if (newTitle.isNotEmpty && newTitle != widget.entry.title) {
      widget.onEdit(newTitle);
    }
  }

  /// 編集をキャンセルする（Requirements: 9.6）
  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      // 元のテキストに戻す
      _textController.text = widget.entry.title;
    });
    // タイルフォーカスに戻す
    _tileFocusNode.requestFocus();
  }

  /// タイルのキーボードイベントを処理する
  ///
  /// - F2: 選択状態でインライン編集モードに切り替える（Requirements: 9.6）
  /// - Delete: 選択状態で目次エントリを削除する（Requirements: 9.8）
  KeyEventResult _handleTileKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (widget.isSelected && !_isEditing) {
      if (event.logicalKey == LogicalKeyboardKey.f2) {
        _startEditing();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.delete) {
        widget.onDelete();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// テキストフィールドのキーボードイベントを処理する
  ///
  /// - Enter: 編集確定（Requirements: 9.7）
  /// - Escape: 編集キャンセル（Requirements: 9.6）
  KeyEventResult _handleTextKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancelEdit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // 奇偶行カラーを決定する（Requirements: 12.1）
    // 奇数行: surfaceContainerLow、偶数行: surface
    final rowColor = widget.index.isOdd
        ? theme.colorScheme.surfaceContainerLow
        : theme.colorScheme.surface;

    // 選択時はハイライト背景色を優先する（Requirements: 9.5）
    final backgroundColor = widget.isSelected
        ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
        : rowColor;

    return Focus(
      focusNode: _tileFocusNode,
      onKeyEvent: _handleTileKeyEvent,
      child: GestureDetector(
        onTap: () {
          // タップ時に選択状態にし、タイルフォーカスを取得する
          widget.onTap();
          _tileFocusNode.requestFocus();
        },
        child: Container(
          color: backgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            children: [
              // ページ番号（1始まり表示）
              SizedBox(
                width: 36,
                child: Text(
                  '${widget.entry.pageIndex + 1}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: 8),
              // 見出しテキスト（表示モード or 編集モード）
              Expanded(
                child: _isEditing ? _buildEditField(theme) : _buildTitleText(theme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 表示モードの見出しテキストを構築する
  Widget _buildTitleText(ThemeData theme) {
    return Text(
      widget.entry.title,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium,
    );
  }

  /// 編集モードのテキストフィールドを構築する（Requirements: 9.6, 9.7）
  Widget _buildEditField(ThemeData theme) {
    return Focus(
      focusNode: FocusNode(), // ダミー（_textFocusNode は TextField に直接渡す）
      onKeyEvent: _handleTextKeyEvent,
      child: TextField(
        controller: _textController,
        focusNode: _textFocusNode,
        style: theme.textTheme.bodyMedium,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
          border: OutlineInputBorder(),
        ),
        // Enterキーで編集確定する（Requirements: 9.7）
        onSubmitted: (_) => _confirmEdit(),
        // フォーカス移動で編集確定する（_textFocusNode リスナーで処理）
        onEditingComplete: _confirmEdit,
      ),
    );
  }
}
