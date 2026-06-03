/// ZipLoadingNotifier の定義ファイル
///
/// ZIPブックのプログレッシブローディング状態を管理する AsyncNotifier。
/// selectedBookProvider を監視し、ブック切替時に前の処理をキャンセルして
/// 新しいストリームを開始する。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/interfaces/zip_streaming_reader.dart';
import '../domain/models/book.dart';
import '../domain/models/cancellation_token.dart';
import '../domain/models/image_entry.dart';
import '../domain/models/zip_exceptions.dart';
import '../domain/models/zip_loading_state.dart';
import '../domain/services/natural_sort_service.dart';
import '../infrastructure/readers/folder_book_content_reader.dart';
import '../infrastructure/readers/progressive_zip_book_content_reader.dart';
import 'providers.dart';

/// ZIPブックのローディング状態を管理する AsyncNotifier。
///
/// - `selectedBookProvider` を監視し、ブック切替時に前の `CancellationToken` をキャンセルする
/// - フォルダブックは `FolderBookContentReader` に委譲する
/// - ZIPブックは `ProgressiveZipBookContentReader` を使ってプログレッシブローディングを開始する
///
/// Requirements: 1.1, 1.2, 1.3, 2.4, 4.4, 5.5
class ZipLoadingNotifier extends AsyncNotifier<ZipLoadingState> {
  CancellationToken? _cancelToken;

  @override
  Future<ZipLoadingState> build() async {
    // 永続ブック優先、null なら一時ブックを使用する（Requirements: 1.6, 1.9）
    final selectedBook = ref.watch(selectedBookProvider);
    final temporaryBook = ref.watch(temporaryBookProvider);
    final book = selectedBook ?? temporaryBook;

    // 前の処理をキャンセル
    _cancelToken?.cancel();
    _cancelToken = null;

    if (book == null) {
      return const ZipLoadingState();
    }

    // フォルダブックは既存処理に委譲
    if (book.type == BookType.folder) {
      const reader = FolderBookContentReader();
      final images = await reader.readImages(book);
      return ZipLoadingState(images: images, isLoading: false);
    }

    // ZIPブックのプログレッシブローディング開始
    return _startProgressiveLoading(book);
  }

  Future<ZipLoadingState> _startProgressiveLoading(Book book) async {
    final token = CancellationToken();
    _cancelToken = token;
    const reader = ProgressiveZipBookContentReader();

    // 総エントリ数を先に取得（プログレス表示の分母）
    final totalCount = await reader.getTotalEntryCount(book);
    if (token.isCancelled) return const ZipLoadingState();

    // 初期状態: ローディング中
    state = AsyncData(ZipLoadingState(
      isLoading: true,
      totalEntryCount: totalCount,
    ));

    // ストリームを非同期で処理（_processStream は 6.2 で実装）
    _processStream(book, token, reader);

    return state.value!;
  }

  void _processStream(
    Book book,
    CancellationToken token,
    ZipStreamingReader reader,
  ) {
    final collectedImages = <ImageEntry>[];
    int skippedCount = 0;

    reader.streamImages(book, token).listen(
      (entry) {
        if (token.isCancelled) return;
        collectedImages.add(entry);
        final current = state.value;
        if (current == null) return;
        state = AsyncData(current.copyWith(
          images: List.unmodifiable(collectedImages),
          processedImageCount: collectedImages.length,
        ));
      },
      onError: (error) {
        if (token.isCancelled) return;
        if (error is ZipCorruptedException) {
          final sorted = NaturalSortService.sort(collectedImages);
          state = AsyncData(ZipLoadingState(
            images: sorted,
            isLoading: false,
            errorMessage: 'ZIPファイルが破損しています',
          ));
        } else if (error is PasswordProtectedZipException) {
          state = AsyncData(const ZipLoadingState(
            isLoading: false,
            errorMessage: 'パスワード付きZIPはサポートされていません',
          ));
        } else {
          skippedCount++;
        }
      },
      onDone: () {
        if (token.isCancelled) return;
        final sorted = NaturalSortService.sort(collectedImages);
        final current = state.value;
        // ソート前の現在インデックスから relativePath を取得してインデックス補正
        final currentIndex = ref.read(currentPageIndexProvider);
        final currentRelativePath =
            current?.images.isNotEmpty == true && currentIndex < current!.images.length
                ? current.images[currentIndex].relativePath
                : null;
        state = AsyncData(ZipLoadingState(
          images: sorted,
          isLoading: false,
          totalEntryCount: current?.totalEntryCount,
          processedImageCount: sorted.length,
          skippedEntryCount: skippedCount,
          errorMessage: skippedCount > 0
              ? '$skippedCount 件のエントリをスキップしました'
              : null,
        ));
        ref.read(currentPageIndexProvider.notifier).correctIndex(currentRelativePath, sorted);
      },
    );
  }
}

/// ZipLoadingNotifier の Provider
///
/// AsyncNotifierProvider として登録する。
/// providers.dart への登録は 6.3 のタスクで行う。
final zipLoadingNotifierProvider =
    AsyncNotifierProvider<ZipLoadingNotifier, ZipLoadingState>(
  ZipLoadingNotifier.new,
);
