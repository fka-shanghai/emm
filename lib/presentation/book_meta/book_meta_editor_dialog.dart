import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/book.dart';
import '../../domain/models/book_meta.dart';
import '../../viewmodels/providers.dart';

/// BookMeta を編集するダイアログ
///
/// - author・issue・series のテキスト入力欄（最大255文字）
/// - tags のテキスト入力欄（最大1000文字、カンマ区切り）
/// - class のドロップダウン（bookClassOptions + 未設定）
/// - 保存ボタン・キャンセルボタン
///
/// Requirements: 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8
class BookMetaEditorDialog extends ConsumerStatefulWidget {
  /// 対象ブック
  final Book book;

  /// 対象ブックの現在の BookMeta
  final BookMeta bookMeta;

  const BookMetaEditorDialog({
    super.key,
    required this.book,
    required this.bookMeta,
  });

  /// ダイアログを表示する
  ///
  /// [book] と [bookMeta] を受け取り、ダイアログを表示する。
  /// Requirements: 2.1, 2.2
  static Future<void> show(
    BuildContext context,
    Book book,
    BookMeta bookMeta,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => BookMetaEditorDialog(
        book: book,
        bookMeta: bookMeta,
      ),
    );
  }

  @override
  ConsumerState<BookMetaEditorDialog> createState() =>
      _BookMetaEditorDialogState();
}

class _BookMetaEditorDialogState extends ConsumerState<BookMetaEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _authorController;
  late final TextEditingController _tagsController;
  late final TextEditingController _issueController;
  late final TextEditingController _seriesController;

  /// class ドロップダウンの選択値。null = 未設定
  String? _selectedClazz;

  /// 保存処理中かどうか
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // 現在の BookMeta 値をプリフィルする（Requirements: 2.2）
    _authorController = TextEditingController(text: widget.bookMeta.author);
    _tagsController = TextEditingController(text: widget.bookMeta.tags);
    _issueController = TextEditingController(text: widget.bookMeta.issue);
    _seriesController = TextEditingController(text: widget.bookMeta.series);
    _selectedClazz =
        widget.bookMeta.clazz.isEmpty ? null : widget.bookMeta.clazz;
  }

  @override
  void dispose() {
    _authorController.dispose();
    _tagsController.dispose();
    _issueController.dispose();
    _seriesController.dispose();
    super.dispose();
  }

  /// 保存ボタン押下時の処理
  ///
  /// Requirements: 2.6, 2.8
  Future<void> _onSave() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    final newMeta = BookMeta(
      author: _authorController.text,
      tags: _tagsController.text,
      issue: _issueController.text,
      clazz: _selectedClazz ?? '',
      series: _seriesController.text,
    );

    try {
      await ref
          .read(appStateProvider.notifier)
          .updateBookMeta(widget.book.id, newMeta);

      // 保存成功 → ダイアログを閉じる（Requirements: 2.6）
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      // 保存失敗 → エラースナックバーを表示し、ダイアログを閉じずに保持する（Requirements: 2.8）
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存に失敗しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  /// キャンセルボタン押下時の処理
  ///
  /// Requirements: 2.7
  void _onCancel() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // bookClassOptions を取得する（Requirements: 2.5）
    final bookClassOptions = ref.watch(bookClassOptionsProvider);

    // 現在の _selectedClazz が bookClassOptions に存在しない場合は null にリセット
    // （外部からオプションが変更された場合の安全対策）
    if (_selectedClazz != null && !bookClassOptions.contains(_selectedClazz)) {
      _selectedClazz = null;
    }

    return KeyboardListener(
      focusNode: FocusNode(),
      autofocus: false,
      onKeyEvent: (event) {
        // ESC キーでダイアログを閉じる（Requirements: 2.7）
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _onCancel();
        }
      },
      child: AlertDialog(
        title: Text(
          'メタ情報を編集: ${widget.book.displayName}',
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // author フィールド（最大255文字）（Requirements: 2.3）
                  TextFormField(
                    controller: _authorController,
                    decoration: const InputDecoration(
                      labelText: '著者 (author)',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 255,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
                    enabled: !_isSaving,
                  ),
                  const SizedBox(height: 12),

                  // tags フィールド（最大1000文字、カンマ区切り）（Requirements: 2.4）
                  TextFormField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'タグ (tags)',
                      hintText: 'タグ1,タグ2,タグ3（カンマ区切りで複数入力）',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 1000,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1000),
                    ],
                    enabled: !_isSaving,
                  ),
                  const SizedBox(height: 12),

                  // issue フィールド（最大255文字）（Requirements: 2.3）
                  TextFormField(
                    controller: _issueController,
                    decoration: const InputDecoration(
                      labelText: '号数 (issue)',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 255,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
                    enabled: !_isSaving,
                  ),
                  const SizedBox(height: 12),

                  // class フィールド（ドロップダウン）（Requirements: 2.5）
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedClazz,
                    decoration: const InputDecoration(
                      labelText: '種別 (class)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      // 「未設定」選択肢
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('（未設定）'),
                      ),
                      // bookClassOptions の各値
                      ...bookClassOptions.map(
                        (option) => DropdownMenuItem<String?>(
                          value: option,
                          child: Text(option),
                        ),
                      ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            setState(() {
                              _selectedClazz = value;
                            });
                          },
                  ),
                  const SizedBox(height: 12),

                  // series フィールド（最大255文字）（Requirements: 2.3）
                  TextFormField(
                    controller: _seriesController,
                    decoration: const InputDecoration(
                      labelText: 'シリーズ名 (series)',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 255,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
                    enabled: !_isSaving,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          // キャンセルボタン（Requirements: 2.7）
          TextButton(
            onPressed: _isSaving ? null : _onCancel,
            child: const Text('キャンセル'),
          ),
          // 保存ボタン（Requirements: 2.6）
          ElevatedButton(
            onPressed: _isSaving ? null : _onSave,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存'),
          ),
        ],
      ),
    );
  }
}
