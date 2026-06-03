/// 画像ビューアの下部に重ねて表示するページインジケーターウィジェット。
///
/// 「現在ページ / 総ページ数」形式のテキストを半透明の背景付きで表示する。
/// ZIPプログレッシブ読み込み中は「N+（処理中）」形式で表示する。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/providers.dart';

/// 「1 / N」または「1 / N+（処理中）」形式のページインジケーターウィジェット
///
/// 画像ビューアの下部に重ねて表示する半透明のインジケーター。
/// 選択中ブックがない場合や画像が0件の場合は非表示になる。
/// ZIPアーカイブ処理中は「N+（処理中）」形式で表示し、
/// 完了後は「N」形式で表示する。
///
/// Requirements: 2.1, 3.3, 3.4
class PageIndicator extends ConsumerWidget {
  const PageIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedBook = ref.watch(selectedBookProvider);

    // ブック未選択時は非表示
    if (selectedBook == null) {
      return const SizedBox.shrink();
    }

    final asyncState = ref.watch(zipLoadingNotifierProvider);

    return asyncState.when(
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
      data: (loadingState) {
        // 画像が0件の場合は非表示
        if (loadingState.images.isEmpty) {
          return const SizedBox.shrink();
        }

        final currentIndex = ref.watch(currentPageIndexProvider);
        final total = loadingState.images.length;
        // 表示は1始まり
        final displayIndex = currentIndex + 1;

        // ローディング中は「N+（処理中）」、完了後は「N」形式
        final label = loadingState.isLoading
            ? '$displayIndex / $total+（処理中）'
            : '$displayIndex / $total';

        return Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
