import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/menubar_book_info_viewmodel.dart';
import '../../viewmodels/providers.dart';

/// メニューバーのブック情報表示ウィジェット
///
/// selectedBookProvider が null の場合は SizedBox.shrink() を返す。
/// zipLoadingNotifierProvider が loading または error 状態の場合も SizedBox.shrink() を返す。
/// 選択中の場合は PageIndicator・ImageFileName・BookFileName を
/// Row で左から順に表示する。
///
/// Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 2.1, 2.2, 2.3
class MenuBarBookInfo extends ConsumerWidget {
  const MenuBarBookInfo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // selectedBookProvider が null → 非表示
    final selectedBook = ref.watch(selectedBookProvider);
    if (selectedBook == null) {
      return const SizedBox.shrink();
    }

    // zipLoadingNotifierProvider が loading/error → 非表示
    final asyncState = ref.watch(zipLoadingNotifierProvider);
    return asyncState.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (loadingState) {
        const viewModel = MenuBarBookInfoViewModel();

        // 現在ページインデックス
        final currentIndex = ref.watch(currentPageIndexProvider);

        // PageIndicator テキスト
        final pageIndicatorText = viewModel.buildPageIndicatorText(
          currentIndex: currentIndex,
          totalImages: loadingState.images.length,
          isLoading: loadingState.isLoading,
        );

        // ImageFileName テキスト（currentImageProvider が null なら空文字列）
        final currentImage = ref.watch(currentImageProvider);
        final imageFileName = currentImage != null
            ? viewModel.buildImageFileName(currentImage.relativePath)
            : '';

        // BookFileName テキスト
        final bookFileName = viewModel.buildBookFileName(selectedBook.displayName);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(pageIndicatorText),
            const SizedBox(width: 16),
            Text(imageFileName),
            const SizedBox(width: 16),
            Text(bookFileName),
          ],
        );
      },
    );
  }
}
