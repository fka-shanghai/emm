import 'package:flutter/material.dart';

/// 空状態を表示するウィジェット
///
/// ブック内に対応画像形式のファイルが存在しない場合や、
/// ブックが未選択の場合に中央に表示する。
///
/// Requirements: 2.7, 5.4
class EmptyStateView extends StatelessWidget {
  /// 表示するメッセージ。
  /// null の場合はデフォルトの「画像が見つかりません」を使用する。
  final String? message;

  /// 表示するアイコン。
  /// null の場合はデフォルトの [Icons.image_not_supported] を使用する。
  final IconData? icon;

  const EmptyStateView({
    super.key,
    this.message,
    this.icon,
  });

  /// ブック未選択時に使用するファクトリコンストラクタ
  const EmptyStateView.noBookSelected({super.key})
      : message = 'ブックを選択してください',
        icon = Icons.menu_book_outlined;

  /// 画像なしブック用のファクトリコンストラクタ
  const EmptyStateView.noImages({super.key})
      : message = '画像が見つかりません',
        icon = Icons.image_not_supported_outlined;

  @override
  Widget build(BuildContext context) {
    final displayMessage = message ?? '画像が見つかりません';
    final displayIcon = icon ?? Icons.image_not_supported_outlined;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            displayIcon,
            size: 64.0,
            color: Colors.grey.shade500,
          ),
          const SizedBox(height: 16.0),
          Text(
            displayMessage,
            style: TextStyle(
              fontSize: 16.0,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
