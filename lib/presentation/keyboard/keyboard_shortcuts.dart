/// キーボードショートカット（Intent・Action・ショートカットマップ）の定義ファイル。
///
/// Flutter の Shortcuts/Actions 機構を使い、[AppCommand] ごとに Intent と Action を定義する。
/// [buildShortcutMap] と [buildActions] を MainScaffold から利用する。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/display_size_state.dart';
import '../../domain/models/input_bindings.dart';
import '../../domain/models/toc_entry.dart';
import '../../domain/services/navigation_service.dart';
import '../../viewmodels/providers.dart';

// ─────────────────────────────────────────────────────────────────────────────
// ドメインモデルの presentation 層拡張
// ─────────────────────────────────────────────────────────────────────────────

/// [KeyBinding] を Flutter の [SingleActivator] に変換する拡張
extension KeyBindingActivator on KeyBinding {
  SingleActivator toActivator() => SingleActivator(
        key,
        control: ctrl,
        shift: shift,
        alt: alt,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Intent 定義
//
// AppCommand と 1対1 に対応する Intent クラス群。
// Shortcuts ウィジェットのキーマップと Actions ウィジェットの両方で使用する。
// ─────────────────────────────────────────────────────────────────────────────

/// 次のページへ移動する Intent
class NextPageIntent extends Intent {
  const NextPageIntent();
}

/// 前のページへ移動する Intent
class PrevPageIntent extends Intent {
  const PrevPageIntent();
}

/// 現在ページを目次に追加する Intent
class AddTocEntryIntent extends Intent {
  const AddTocEntryIntent();
}

/// フィット/実寸トグルの Intent
class ToggleFitModeIntent extends Intent {
  const ToggleFitModeIntent();
}

/// ズームインの Intent
class ZoomInIntent extends Intent {
  const ZoomInIntent();
}

/// ズームアウトの Intent
class ZoomOutIntent extends Intent {
  const ZoomOutIntent();
}

/// 最初のページへジャンプする Intent
class JumpToFirstIntent extends Intent {
  const JumpToFirstIntent();
}

/// 最後のページへジャンプする Intent
class JumpToLastIntent extends Intent {
  const JumpToLastIntent();
}

/// ページ番号入力ダイアログを表示してジャンプする Intent
class JumpToPageIntent extends Intent {
  const JumpToPageIntent();
}

/// フィットモードに切り替える Intent（Cキー）
class SetDisplaySizeFitIntent extends Intent {
  const SetDisplaySizeFitIntent();
}

/// 原寸モードに切り替える Intent（Xキー）
class SetDisplaySizeActualSizeIntent extends Intent {
  const SetDisplaySizeActualSizeIntent();
}

/// 縦横フィットモードに切り替える Intent（Vキー）
class SetDisplaySizeDimensionFitIntent extends Intent {
  const SetDisplaySizeDimensionFitIntent();
}

/// 指定サイズ入力ダイアログを表示する Intent（Bキー）
class SetDisplaySizeCustomIntent extends Intent {
  const SetDisplaySizeCustomIntent();
}

// ─────────────────────────────────────────────────────────────────────────────
// AppCommand → Intent の変換
// ─────────────────────────────────────────────────────────────────────────────

/// [AppCommand] を対応する [Intent] インスタンスに変換する
Intent commandToIntent(AppCommand command) => switch (command) {
      AppCommand.nextPage => const NextPageIntent(),
      AppCommand.prevPage => const PrevPageIntent(),
      AppCommand.addTocEntry => const AddTocEntryIntent(),
      AppCommand.toggleFitMode => const ToggleFitModeIntent(),
      AppCommand.zoomIn => const ZoomInIntent(),
      AppCommand.zoomOut => const ZoomOutIntent(),
      AppCommand.jumpToFirst => const JumpToFirstIntent(),
      AppCommand.jumpToLast => const JumpToLastIntent(),
      AppCommand.jumpToPage => const JumpToPageIntent(),
      AppCommand.setDisplaySizeFit => const SetDisplaySizeFitIntent(),
      AppCommand.setDisplaySizeActualSize =>
        const SetDisplaySizeActualSizeIntent(),
      AppCommand.setDisplaySizeDimensionFit =>
        const SetDisplaySizeDimensionFitIntent(),
      AppCommand.setDisplaySizeCustom => const SetDisplaySizeCustomIntent(),
    };

// ─────────────────────────────────────────────────────────────────────────────
// Action 定義
// ─────────────────────────────────────────────────────────────────────────────

/// 次のページへ移動する Action
///
/// Requirements: 2.2, 2.4, 3.1, 3.2, 3.3, 3.5, 3.7
class NextPageAction extends ContextAction<NextPageIntent> {
  final WidgetRef ref;
  NextPageAction(this.ref);

  @override
  void invoke(NextPageIntent intent, [BuildContext? context]) {
    final loadingState = ref.read(zipLoadingNotifierProvider).value;
    final images = loadingState?.images;
    if (images == null || images.isEmpty) return;
    final current = ref.read(currentPageIndexProvider);
    final int nextIndex;
    if (loadingState!.isLoading) {
      // ローディング中: ラップアラウンドなし、処理済み範囲内に制限
      nextIndex = NavigationService.nextIndexDuringLoading(
        current,
        images.length,
      );
    } else {
      // ローディング完了: ラップアラウンドあり
      nextIndex = NavigationService.nextIndex(current, images.length);
    }
    ref.read(currentPageIndexProvider.notifier).setIndex(nextIndex);
  }

  @override
  bool isEnabled(NextPageIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null;
}

/// 前のページへ移動する Action
///
/// Requirements: 2.3, 2.5, 3.1, 3.2, 3.4, 3.6, 3.8
class PrevPageAction extends ContextAction<PrevPageIntent> {
  final WidgetRef ref;
  PrevPageAction(this.ref);

  @override
  void invoke(PrevPageIntent intent, [BuildContext? context]) {
    final loadingState = ref.read(zipLoadingNotifierProvider).value;
    final images = loadingState?.images;
    if (images == null || images.isEmpty) return;
    final current = ref.read(currentPageIndexProvider);
    final int prevIndex;
    if (loadingState!.isLoading) {
      // ローディング中: ラップアラウンドなし、0未満にならない
      prevIndex = NavigationService.prevIndexDuringLoading(current);
    } else {
      // ローディング完了: ラップアラウンドあり
      prevIndex = NavigationService.prevIndex(current, images.length);
    }
    ref.read(currentPageIndexProvider.notifier).setIndex(prevIndex);
  }

  @override
  bool isEnabled(PrevPageIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null;
}

/// 現在ページを目次に追加する Action
///
/// Requirements: 9.2, 9.3
class AddTocEntryAction extends ContextAction<AddTocEntryIntent> {
  final WidgetRef ref;
  static const _uuid = Uuid();
  AddTocEntryAction(this.ref);

  @override
  Future<void> invoke(AddTocEntryIntent intent, [BuildContext? context]) async {
    final selectedBook = ref.read(selectedBookProvider);
    if (selectedBook == null) return;
    final pageIndex = ref.read(currentPageIndexProvider);
    final currentImage = ref.read(currentImageProvider);
    if (currentImage == null) return;

    final relativePath = currentImage.relativePath;
    final parts = relativePath.replaceAll('\\', '/').split('/');
    final fileName = parts.lastWhere(
      (p) => p.isNotEmpty,
      orElse: () => relativePath,
    );

    await ref.read(appStateProvider.notifier).addTocEntry(
          selectedBook.id,
          TocEntry(id: _uuid.v4(), pageIndex: pageIndex, title: fileName),
        );
  }

  @override
  bool isEnabled(AddTocEntryIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null &&
      ref.read(currentImageProvider) != null;
}

/// フィット/実寸トグルの Action
///
/// Requirements: 6.3
class ToggleFitModeAction extends ContextAction<ToggleFitModeIntent> {
  final WidgetRef ref;
  ToggleFitModeAction(this.ref);

  @override
  void invoke(ToggleFitModeIntent intent, [BuildContext? context]) =>
      ref.read(zoomStateProvider.notifier).toggleFitMode();
}

/// ズームインの Action
///
/// Requirements: 6.1, 6.2
class ZoomInAction extends ContextAction<ZoomInIntent> {
  final WidgetRef ref;
  ZoomInAction(this.ref);

  @override
  void invoke(ZoomInIntent intent, [BuildContext? context]) =>
      ref.read(zoomStateProvider.notifier).zoomIn();
}

/// ズームアウトの Action
///
/// Requirements: 6.1, 6.2
class ZoomOutAction extends ContextAction<ZoomOutIntent> {
  final WidgetRef ref;
  ZoomOutAction(this.ref);

  @override
  void invoke(ZoomOutIntent intent, [BuildContext? context]) =>
      ref.read(zoomStateProvider.notifier).zoomOut();
}

/// 最初のページへジャンプする Action
///
/// Requirements: 3.10
class JumpToFirstAction extends ContextAction<JumpToFirstIntent> {
  final WidgetRef ref;
  JumpToFirstAction(this.ref);

  @override
  void invoke(JumpToFirstIntent intent, [BuildContext? context]) {
    final loadingState = ref.read(zipLoadingNotifierProvider).value;
    final images = loadingState?.images;
    if (images == null || images.isEmpty) return;
    final current = ref.read(currentPageIndexProvider);
    final newIndex = NavigationService.jumpToFirst(current, images.length);
    ref.read(currentPageIndexProvider.notifier).setIndex(newIndex);
  }

  @override
  bool isEnabled(JumpToFirstIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null;
}

/// 最後のページへジャンプする Action
///
/// Requirements: 3.11
class JumpToLastAction extends ContextAction<JumpToLastIntent> {
  final WidgetRef ref;
  JumpToLastAction(this.ref);

  @override
  void invoke(JumpToLastIntent intent, [BuildContext? context]) {
    final loadingState = ref.read(zipLoadingNotifierProvider).value;
    final images = loadingState?.images;
    if (images == null || images.isEmpty) return;
    final current = ref.read(currentPageIndexProvider);
    final newIndex = NavigationService.jumpToLast(current, images.length);
    ref.read(currentPageIndexProvider.notifier).setIndex(newIndex);
  }

  @override
  bool isEnabled(JumpToLastIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null;
}

/// ページ番号入力ダイアログを表示してジャンプする Action
///
/// Requirements: 3.12, 3.13, 3.14, 3.15
class JumpToPageAction extends ContextAction<JumpToPageIntent> {
  final WidgetRef ref;
  JumpToPageAction(this.ref);

  @override
  Future<void> invoke(JumpToPageIntent intent, [BuildContext? context]) async {
    if (context == null) return;
    final loadingState = ref.read(zipLoadingNotifierProvider).value;
    final images = loadingState?.images;
    if (images == null || images.isEmpty) return;

    final total = images.length;
    final current = ref.read(currentPageIndexProvider);

    // ページ番号入力ダイアログを表示する（1始まり）
    final input = await showDialog<int>(
      context: context,
      builder: (dialogContext) => _PageJumpDialog(
        currentPage: current + 1,
        totalPages: total,
      ),
    );

    if (input == null) return;

    final newIndex = NavigationService.clampedJumpToPage(input, total);
    ref.read(currentPageIndexProvider.notifier).setIndex(newIndex);
  }

  @override
  bool isEnabled(JumpToPageIntent intent, [BuildContext? context]) =>
      ref.read(selectedBookProvider) != null;
}

/// ページ番号入力ダイアログ
///
/// ユーザーが移動先のページ番号（1始まり）を入力するダイアログ。
/// 確定時に入力値（int）を返す。キャンセル時は null を返す。
class _PageJumpDialog extends StatefulWidget {
  final int currentPage;
  final int totalPages;

  const _PageJumpDialog({
    required this.currentPage,
    required this.totalPages,
  });

  @override
  State<_PageJumpDialog> createState() => _PageJumpDialogState();
}

class _PageJumpDialogState extends State<_PageJumpDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentPage.toString(),
    );
    // テキストを全選択状態にする
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null) return;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ページへ移動'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ページ番号を入力してください（1〜${widget.totalPages}）'),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              hintText: '例: ${widget.currentPage}',
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _confirm(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          onPressed: _confirm,
          child: const Text('移動'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 表示サイズモード切り替え Action 群
// ─────────────────────────────────────────────────────────────────────────────

/// フィットモードに切り替える Action（Cキー）
///
/// Requirements: 11.1
class SetDisplaySizeFitAction
    extends ContextAction<SetDisplaySizeFitIntent> {
  final WidgetRef ref;
  SetDisplaySizeFitAction(this.ref);

  @override
  void invoke(SetDisplaySizeFitIntent intent, [BuildContext? context]) =>
      ref.read(displaySizeProvider.notifier).setMode(DisplaySizeMode.fit);
}

/// 原寸モードに切り替える Action（Xキー）
///
/// Requirements: 11.2
class SetDisplaySizeActualSizeAction
    extends ContextAction<SetDisplaySizeActualSizeIntent> {
  final WidgetRef ref;
  SetDisplaySizeActualSizeAction(this.ref);

  @override
  void invoke(
    SetDisplaySizeActualSizeIntent intent, [
    BuildContext? context,
  ]) =>
      ref
          .read(displaySizeProvider.notifier)
          .setMode(DisplaySizeMode.actualSize);
}

/// 縦横フィットモードに切り替える Action（Vキー）
///
/// Requirements: 11.3
class SetDisplaySizeDimensionFitAction
    extends ContextAction<SetDisplaySizeDimensionFitIntent> {
  final WidgetRef ref;
  SetDisplaySizeDimensionFitAction(this.ref);

  @override
  void invoke(
    SetDisplaySizeDimensionFitIntent intent, [
    BuildContext? context,
  ]) =>
      ref
          .read(displaySizeProvider.notifier)
          .setMode(DisplaySizeMode.dimensionFit);
}

/// 指定サイズ入力ダイアログを表示して指定サイズモードに切り替える Action（Bキー）
///
/// Requirements: 11.4, 11.5
class SetDisplaySizeCustomAction
    extends ContextAction<SetDisplaySizeCustomIntent> {
  final WidgetRef ref;
  SetDisplaySizeCustomAction(this.ref);

  @override
  Future<void> invoke(
    SetDisplaySizeCustomIntent intent, [
    BuildContext? context,
  ]) async {
    if (context == null) return;

    final input = await showDialog<CustomSizeInput>(
      context: context,
      builder: (dialogContext) => const _CustomSizeDialog(),
    );

    if (input == null) return;
    ref.read(displaySizeProvider.notifier).setCustomMode(input);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 指定サイズ入力ダイアログ
// ─────────────────────────────────────────────────────────────────────────────

/// 表示サイズ指定ダイアログ
///
/// 縦ピクセル数・横ピクセル数・倍率（%）のいずれかを選択して入力できるダイアログ。
/// 確定時に [CustomSizeInput] を返す。キャンセル時は null を返す。
/// 0以下の無効値の場合はダイアログを閉じずに再入力を促す。
///
/// Requirements: 11.4
class _CustomSizeDialog extends StatefulWidget {
  const _CustomSizeDialog();

  @override
  State<_CustomSizeDialog> createState() => _CustomSizeDialogState();
}

enum _InputMode { height, width, scale }

class _CustomSizeDialogState extends State<_CustomSizeDialog> {
  _InputMode _selectedMode = _InputMode.height;
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _controller.selection = const TextSelection.collapsed(offset: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    final value = double.tryParse(text);

    if (value == null) {
      setState(() => _errorText = '数値を入力してください');
      return;
    }
    if (value <= 0) {
      setState(() => _errorText = '0より大きい値を入力してください');
      return;
    }

    final CustomSizeInput input = switch (_selectedMode) {
      _InputMode.height => CustomSizeByHeight(value),
      _InputMode.width => CustomSizeByWidth(value),
      _InputMode.scale => CustomSizeByScale(value),
    };

    Navigator.of(context).pop(input);
  }

  String get _hintText => switch (_selectedMode) {
        _InputMode.height => '例: 1080',
        _InputMode.width => '例: 1920',
        _InputMode.scale => '例: 150',
      };

  String get _labelText => switch (_selectedMode) {
        _InputMode.height => '縦ピクセル数 (px)',
        _InputMode.width => '横ピクセル数 (px)',
        _InputMode.scale => '倍率 (%)',
      };

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('表示サイズを指定'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('入力方式を選択してください'),
          const SizedBox(height: 8),
          // 入力方式ラジオボタン（RadioGroup で管理）
          RadioGroup<_InputMode>(
            groupValue: _selectedMode,
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _selectedMode = v;
                _errorText = null;
              });
            },
            child: Column(
              children: [
                RadioListTile<_InputMode>(
                  title: const Text('縦ピクセル数'),
                  value: _InputMode.height,
                  dense: true,
                ),
                RadioListTile<_InputMode>(
                  title: const Text('横ピクセル数'),
                  value: _InputMode.width,
                  dense: true,
                ),
                RadioListTile<_InputMode>(
                  title: const Text('倍率 (%)'),
                  value: _InputMode.scale,
                  dense: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: InputDecoration(
              labelText: _labelText,
              hintText: _hintText,
              border: const OutlineInputBorder(),
              errorText: _errorText,
            ),
            onSubmitted: (_) => _confirm(),
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          onPressed: _confirm,
          child: const Text('適用'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shortcuts マップ生成ヘルパー
// ─────────────────────────────────────────────────────────────────────────────

/// [InputBindings] から Flutter の [Shortcuts] ウィジェット用マップを生成する
///
/// MainScaffold の Shortcuts ウィジェットに渡す。
/// バインディング設定が変わると自動的に再ビルドされる。
Map<ShortcutActivator, Intent> buildShortcutMap(InputBindings bindings) {
  final result = <ShortcutActivator, Intent>{};
  for (final command in AppCommand.values) {
    final intent = commandToIntent(command);
    for (final binding in bindings.bindingsFor(command)) {
      result[binding.toActivator()] = intent;
    }
  }
  return result;
}

/// [WidgetRef] から全 Action を生成して返す
///
/// MainScaffold の Actions ウィジェットに渡す。
Map<Type, Action<Intent>> buildActions(WidgetRef ref) => {
      NextPageIntent: NextPageAction(ref),
      PrevPageIntent: PrevPageAction(ref),
      AddTocEntryIntent: AddTocEntryAction(ref),
      ToggleFitModeIntent: ToggleFitModeAction(ref),
      ZoomInIntent: ZoomInAction(ref),
      ZoomOutIntent: ZoomOutAction(ref),
      JumpToFirstIntent: JumpToFirstAction(ref),
      JumpToLastIntent: JumpToLastAction(ref),
      JumpToPageIntent: JumpToPageAction(ref),
      SetDisplaySizeFitIntent: SetDisplaySizeFitAction(ref),
      SetDisplaySizeActualSizeIntent: SetDisplaySizeActualSizeAction(ref),
      SetDisplaySizeDimensionFitIntent: SetDisplaySizeDimensionFitAction(ref),
      SetDisplaySizeCustomIntent: SetDisplaySizeCustomAction(ref),
    };
