import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/providers.dart';
import 'resizable_divider.dart';

/// 左ペイン・中央ペイン・右ペインの3分割レイアウト
///
/// - 左ペイン: `paneWidthsProvider.leftPaneWidth` の固定幅
/// - 中央ペイン: 残余幅（`Expanded`）
/// - 右ペイン: `paneWidthsProvider.rightPaneWidth` の固定幅
/// - ペイン間には `ResizableDivider` を配置し、ドラッグで幅を変更できる
/// - ドラッグ量を `PaneWidthsNotifier` に反映し、debounce(500ms) 後に永続化する
///
/// Requirements: 8.1, 8.2, 8.3, 8.4, 8.5
class ThreePaneLayout extends ConsumerStatefulWidget {
  /// 左ペイン（目次）に表示するウィジェット
  final Widget leftPane;

  /// 中央ペイン（画像ビューア）に表示するウィジェット
  final Widget centerPane;

  /// 右ペイン（ブックリスト）に表示するウィジェット
  final Widget rightPane;

  const ThreePaneLayout({
    super.key,
    required this.leftPane,
    required this.centerPane,
    required this.rightPane,
  });

  @override
  ConsumerState<ThreePaneLayout> createState() => _ThreePaneLayoutState();
}

class _ThreePaneLayoutState extends ConsumerState<ThreePaneLayout> {
  /// 左ディバイダーのドラッグ処理
  ///
  /// delta.dx が正なら左ペインを広げ、負なら狭める。
  void _onLeftDividerDrag(double delta) {
    final notifier = ref.read(paneWidthsProvider.notifier);
    final current = ref.read(paneWidthsProvider).leftPaneWidth;
    notifier.updateLeftWidth(current + delta);
  }

  /// 右ディバイダーのドラッグ処理
  ///
  /// delta.dx が正なら右ペインを狭め、負なら広げる（右ペインは右端固定のため逆方向）。
  void _onRightDividerDrag(double delta) {
    final notifier = ref.read(paneWidthsProvider.notifier);
    final current = ref.read(paneWidthsProvider).rightPaneWidth;
    notifier.updateRightWidth(current - delta);
  }

  @override
  Widget build(BuildContext context) {
    final paneWidths = ref.watch(paneWidthsProvider);

    return Row(
      children: [
        // 左ペイン（目次）
        SizedBox(
          width: paneWidths.leftPaneWidth,
          child: ClipRect(child: widget.leftPane),
        ),

        // 左ディバイダー（リサイザブル）
        ResizableDivider(onDrag: _onLeftDividerDrag),

        // 中央ペイン（画像ビューア）- 残余幅を占有
        Expanded(
          child: ClipRect(child: widget.centerPane),
        ),

        // 右ディバイダー（リサイザブル）
        ResizableDivider(onDrag: _onRightDividerDrag),

        // 右ペイン（ブックリスト）
        SizedBox(
          width: paneWidths.rightPaneWidth,
          child: ClipRect(child: widget.rightPane),
        ),
      ],
    );
  }
}
