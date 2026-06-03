/// ページ進捗を横幅いっぱいのバーで表示するカスタムペイントウィジェット。
///
/// クリックでページジャンプも可能。10ページごとに目盛り線を表示する。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/page_progress_service.dart';
import '../../viewmodels/providers.dart';
import 'status_bar.dart';

/// 現在ページの進捗を表示するカスタムペイントの横幅いっぱいのプログレスバー
///
/// - [PageProgressService.computeProgressValue] で算出した value を塗りつぶし幅に反映する
/// - `totalPages >= 10` のとき 10ページごとに目盛り線を描画する
/// - [Tooltip] でマウスオーバー時に「現在ページ / 総ページ」を表示する
/// - [GestureDetector.onTapDown] で [clickToPageIndex] を使ってクリック位置に対応するページへジャンプする
/// - ブック未選択時は非活性（グレー背景）表示にする
///
/// Requirements: 13.3, 13.4, 13.5, 13.7, 13.8, 13.9, 13.10
class PageProgressIndicator extends ConsumerWidget {
  const PageProgressIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loadingState = ref.watch(zipLoadingNotifierProvider).value;
    final totalPages = loadingState?.images.length ?? 0;
    final currentIndex = ref.watch(currentPageIndexProvider);
    final isActive = ref.watch(selectedBookProvider) != null && totalPages > 0;

    return Tooltip(
      message: isActive ? '${currentIndex + 1} / $totalPages' : '',
      child: GestureDetector(
        onTapDown: isActive
            ? (details) {
                final width = context.size?.width ?? 1.0;
                final clickX = details.localPosition.dx;
                final targetIndex =
                    clickToPageIndex(clickX, width, totalPages);
                ref
                    .read(currentPageIndexProvider.notifier)
                    .setIndex(targetIndex);
              }
            : null,
        child: CustomPaint(
          painter: _ProgressPainter(
            progress: isActive
                ? computeProgressValue(currentIndex, totalPages)
                : null,
            totalPages: totalPages,
            theme: Theme.of(context),
          ),
          size: const Size(double.infinity, kStatusBarHeight),
        ),
      ),
    );
  }
}

/// 進捗バーを描画するカスタムペインター
///
/// - [progress] が null の場合は非活性（グレー背景のみ）表示にする
/// - [totalPages] >= 10 の場合は 10ページごとに目盛り線を描画する
class _ProgressPainter extends CustomPainter {
  const _ProgressPainter({
    required this.progress,
    required this.totalPages,
    required this.theme,
  });

  /// 進捗値（0.0〜1.0）。null = 非活性
  final double? progress;

  /// 総ページ数
  final int totalPages;

  /// テーマ情報
  final ThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    // 背景を描画する
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = theme.colorScheme.surfaceContainerLow,
    );

    // 非活性時は背景のみ描画して終了
    if (progress == null) return;

    // 進捗バーを描画する
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width * progress!, size.height),
      Paint()..color = theme.colorScheme.primary.withValues(alpha: 0.6),
    );

    // totalPages >= 10 のとき 10ページごとに目盛り線を描画する
    if (totalPages >= 10) {
      final tickPaint = Paint()
        ..color = theme.colorScheme.onSurface.withValues(alpha: 0.3)
        ..strokeWidth = 1.0;
      for (int i = 10; i < totalPages; i += 10) {
        final x = size.width * i / (totalPages - 1);
        canvas.drawLine(
          Offset(x, size.height * 0.3),
          Offset(x, size.height * 0.7),
          tickPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.progress != progress || old.totalPages != totalPages;
}
