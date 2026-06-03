/// アプリ最下部に表示するステータスバーウィジェット。
///
/// ペイン幅に追従しながら中央に [PageProgressIndicator] を配置する。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/providers.dart';
import 'page_progress_indicator.dart';

/// ステータスバーの固定高さ（px）
///
/// [StatusBar] および [PageProgressIndicator] の高さ基準として使用する。
const double kStatusBarHeight = 20.0;

/// アプリ最下部に表示するステータスバー
///
/// 3列（左空白・[PageProgressIndicator]・右空白）の [Row] で構成される。
/// - 左空白: `paneWidths.leftPaneWidth + 8.0`（ディバイダー幅8pxを含む）
/// - 中央列: `Expanded` で [PageProgressIndicator] を配置し、ペイン幅変更に追従させる
/// - 右空白: `paneWidths.rightPaneWidth + 8.0`（ディバイダー幅8pxを含む）
/// - 固定高さ: [kStatusBarHeight]（20px）
///
/// Requirements: 13.1, 13.2, 13.3, 13.4, 13.5, 13.6
class StatusBar extends ConsumerWidget {
  /// [ResizableDivider] の幅（px）
  static const double _dividerWidth = 8.0;

  const StatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paneWidths = ref.watch(paneWidthsProvider);

    return SizedBox(
      height: kStatusBarHeight,
      child: Row(
        children: [
          // 左空白：左ペイン幅 + ディバイダー幅
          SizedBox(width: paneWidths.leftPaneWidth + _dividerWidth),

          // 中央列：プログレスインジケーター（残余幅を占有）
          const Expanded(
            child: PageProgressIndicator(),
          ),

          // 右空白：右ペイン幅 + ディバイダー幅
          SizedBox(width: paneWidths.rightPaneWidth + _dividerWidth),
        ],
      ),
    );
  }
}
