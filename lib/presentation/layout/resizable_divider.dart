import 'package:flutter/material.dart';

/// ドラッグで隣接ペインの幅を変更するリサイザブルディバイダー
///
/// - `GestureDetector` の `onHorizontalDragUpdate` でドラッグを検知する
/// - ホバー時にカーソルを `SystemMouseCursors.resizeColumn` に変更する
/// - 幅 8px の縦線として表示する
/// - 最小幅クランプや debounce は呼び出し元（ThreePaneLayout）で処理する
///
/// Requirements: 8.5
class ResizableDivider extends StatelessWidget {
  /// ドラッグ量（delta.dx）を受け取るコールバック
  final ValueChanged<double> onDrag;

  const ResizableDivider({
    super.key,
    required this.onDrag,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        onHorizontalDragUpdate: (details) {
          onDrag(details.delta.dx);
        },
        child: Container(
          width: 8.0,
          color: Theme.of(context).dividerColor,
        ),
      ),
    );
  }
}
