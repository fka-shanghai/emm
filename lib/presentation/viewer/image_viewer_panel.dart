// 画像ビューアパネル
//
// `ImageCanvas`、`PageIndicator`、`EmptyStateView` を統合したウィジェット。
// ビューア全体を `DropTarget` でラップし、画像ビューア領域へのドロップで一時ブックを表示する。
//
// 表示優先順位:
//   永続ブック（selectedBookProvider が非null）→ 通常のビューア表示
//   一時ブック（temporaryBookProvider が非null、selectedBook が null）→ バナー + 空状態
//   ブック未選択かつ一時ブックなし → EmptyStateView.noBookSelected
//
// ドロップ処理:
//   複数ファイルがドロップされた場合は最初の有効なブックのみ処理する
//   有効なブック: temporaryBookProvider に設定し、selectedBookIdProvider を null に
//   無効なファイル: スナックバーで「対応していないファイル形式です」を3秒表示
//
// Requirements: 1.2, 1.6, 1.7, 1.8, 2.1, 2.2, 4.1, 4.3

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/book.dart';
import '../../domain/services/book_validator.dart';
import '../../viewmodels/providers.dart';
import 'empty_state_view.dart';
import 'image_canvas.dart';
import 'page_indicator.dart';

/// 画像ビューアパネル
///
/// `ImageCanvas`、`PageIndicator`、`EmptyStateView` を統合したウィジェット。
/// - ブック未選択かつ一時ブックなし: `EmptyStateView.noBookSelected` を表示する
/// - 一時ブックあり（永続ブック未選択）: 「一時表示中」バナーを表示する
/// - 画像0件かつローディング中: `CircularProgressIndicator` を表示する
/// - 画像0件かつローディング完了: エラーメッセージまたは `EmptyStateView.noImages` を表示する
/// - 画像あり: `ImageCanvas` と `PageIndicator` を `Stack` で重ねて表示する
///   ローディング中は右下に `_LoadingProgressIndicator` を重ねる
///
/// Requirements: 1.2, 1.6, 1.7, 1.8, 2.1, 2.2, 4.1, 4.3
class ImageViewerPanel extends ConsumerStatefulWidget {
  const ImageViewerPanel({super.key});

  @override
  ConsumerState<ImageViewerPanel> createState() => _ImageViewerPanelState();
}

class _ImageViewerPanelState extends ConsumerState<ImageViewerPanel> {
  static const _uuid = Uuid();

  /// ドラッグ中かどうかのフラグ（ハイライト表示に使用）
  bool _isDragging = false;

  /// ドラッグ開始時にハイライトを表示する
  void _onDragEntered(DropEventDetails details) {
    setState(() {
      _isDragging = true;
    });
  }

  /// ドラッグ終了時（キャンセル）にハイライトを非表示にする
  void _onDragExited(DropEventDetails details) {
    setState(() {
      _isDragging = false;
    });
  }

  /// ドロップされたファイルを処理する
  ///
  /// 複数ファイルがドロップされた場合は最初の有効なブックのみ処理する。
  /// 無効なファイルのみの場合はスナックバーを表示する。
  void _onDrop(DropDoneDetails details) {
    setState(() {
      _isDragging = false;
    });

    final paths = details.files.map((f) => f.path).toList();
    if (paths.isEmpty) return;

    bool handledValid = false;
    bool hasInvalidOnly = false;

    for (final path in paths) {
      final result = BookValidator.validate(path);

      switch (result) {
        case ValidBook(:final type):
          if (!handledValid) {
            // 最初の有効なブックのみ処理する
            _handleValidBook(path, type);
            handledValid = true;
          }
        case InvalidBook():
          if (!handledValid) {
            hasInvalidOnly = true;
          }
      }
    }

    // 有効なブックが1件もなかった場合はスナックバーを表示する
    if (!handledValid && hasInvalidOnly && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('対応していないファイル形式です'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  /// 有効なブックを一時ブックとして設定する
  ///
  /// [path] のブックを `temporaryBookProvider` に設定し、
  /// 永続ブックの選択（`selectedBookIdProvider`）を null にする。
  void _handleValidBook(String path, BookType type) {
    final displayName = _extractDisplayName(path);
    final book = Book(
      id: _uuid.v4(),
      path: path,
      type: type,
      displayName: displayName,
      addedAt: DateTime.now(),
    );

    ref.read(temporaryBookProvider.notifier).setBook(book);
    ref.read(selectedBookIdProvider.notifier).select(null);
  }

  /// パスからファイル名またはフォルダ名を抽出する
  String _extractDisplayName(String path) {
    // Windows/Unix 両対応: 最後のセパレータ以降を取得する
    final normalized = path.replaceAll('\\', '/');
    final parts = normalized.split('/');
    // 末尾が空（末尾スラッシュ）の場合は1つ前を使う
    final name = parts.lastWhere((p) => p.isNotEmpty, orElse: () => path);
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final selectedBook = ref.watch(selectedBookProvider);
    final temporaryBook = ref.watch(temporaryBookProvider);

    return DropTarget(
      onDragEntered: _onDragEntered,
      onDragExited: _onDragExited,
      onDragDone: _onDrop,
      child: Stack(
        children: [
          // メインコンテンツ
          Positioned.fill(
            child: _buildMainContent(context, selectedBook, temporaryBook),
          ),
          // ドラッグ中のハイライトオーバーレイ
          if (_isDragging)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 3.0,
                    ),
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// メインコンテンツを構築する
  ///
  /// 表示優先順位:
  /// 1. 永続ブックが選択されている → 通常のビューア
  /// 2. 一時ブックがある → 「一時表示中」バナー + 空状態
  /// 3. どちらもない → ブック未選択の空状態
  Widget _buildMainContent(
    BuildContext context,
    Book? selectedBook,
    Book? temporaryBook,
  ) {
    // 永続ブックが選択されている場合は通常のビューアを表示する
    if (selectedBook != null) {
      return _buildViewerContent();
    }

    // 一時ブックが設定されている場合は「一時表示中」バナーを表示する
    if (temporaryBook != null) {
      return _buildTemporaryBookView(context, temporaryBook);
    }

    // ブック未選択かつ一時ブックなし
    return const EmptyStateView.noBookSelected();
  }

  /// 通常のビューアコンテンツを構築する（永続ブック選択時）
  Widget _buildViewerContent() {
    final asyncState = ref.watch(zipLoadingNotifierProvider);

    return asyncState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _buildError(error.toString()),
      data: (loadingState) {
        // 画像0件かつローディング完了 → エラーメッセージまたは「画像が見つかりません」
        if (!loadingState.isLoading && loadingState.images.isEmpty) {
          if (loadingState.errorMessage != null) {
            return _buildError(loadingState.errorMessage!);
          }
          return const EmptyStateView.noImages();
        }

        // 画像0件かつローディング中 → スピナー
        if (loadingState.images.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        // 現在表示する画像を取得する
        final currentImage = ref.watch(currentImageProvider);

        // currentImage が null の場合（インデックス範囲外など）は先頭画像を使う
        final imageEntry = currentImage ?? loadingState.images.first;

        return Stack(
          children: [
            // 画像キャンバス（全体を占有）
            Positioned.fill(
              child: ImageCanvas(imageEntry: imageEntry),
            ),
            // ページインジケーター（下部中央に配置）
            // Requirements 2.1（基準1 改訂）: 実装は維持するが画面上には表示しない
            const Positioned.fill(
              child: Visibility(
                visible: false,
                child: PageIndicator(),
              ),
            ),
            // ローディング中インジケーター（右下）
            if (loadingState.isLoading)
              const Positioned(
                right: 16,
                bottom: 48,
                child: _LoadingProgressIndicator(),
              ),
          ],
        );
      },
    );
  }

  /// 一時ブック表示ビューを構築する
  ///
  /// 「一時表示中: {displayName}」バナーと画像ビューアを表示する。
  /// Requirements: 1.6, 1.7, 1.9
  Widget _buildTemporaryBookView(BuildContext context, Book temporaryBook) {
    final asyncState = ref.watch(zipLoadingNotifierProvider);

    return Column(
      children: [
        // 「一時表示中」バナー
        _TemporaryBookBanner(book: temporaryBook),
        // 画像コンテンツ
        Expanded(
          child: asyncState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _buildError(error.toString()),
            data: (loadingState) {
              // 画像0件かつローディング完了
              if (!loadingState.isLoading && loadingState.images.isEmpty) {
                if (loadingState.errorMessage != null) {
                  return _buildError(loadingState.errorMessage!);
                }
                return const EmptyStateView.noImages();
              }

              // 画像0件かつローディング中
              if (loadingState.images.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              // 現在表示する画像を取得する
              final currentImage = ref.watch(currentImageProvider);
              final imageEntry = currentImage ?? loadingState.images.first;

              return Stack(
                children: [
                  Positioned.fill(
                    child: ImageCanvas(imageEntry: imageEntry),
                  ),
                  if (loadingState.isLoading)
                    const Positioned(
                      right: 16,
                      bottom: 48,
                      child: _LoadingProgressIndicator(),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// エラー表示ウィジェットを構築する
  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// 一時ブックの「一時表示中」バナー
///
/// `temporaryBookProvider` が設定されている間、ビューア上部に帯状に表示する。
/// 「一時表示中: {displayName}」形式でファイル名を示す。
///
/// Requirements: 1.7
class _TemporaryBookBanner extends StatelessWidget {
  const _TemporaryBookBanner({required this.book});

  /// 表示する一時ブック
  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      color: theme.colorScheme.tertiaryContainer,
      child: Row(
        children: [
          Icon(
            Icons.visibility_outlined,
            size: 16.0,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              '一時表示中: ${book.displayName}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// ローディング中プログレスインジケーター
///
/// `ZipLoadingState.totalEntryCount` と `processedImageCount` を使って
/// 「処理済み / 総エントリ数」形式のプログレス情報を表示する。
///
/// - `totalEntryCount` が null の場合: `"処理中... (N件処理済み)"` 形式
/// - `totalEntryCount` が非 null の場合: `"N / M"` 形式
///
/// Requirements: 2.3
class _LoadingProgressIndicator extends ConsumerWidget {
  const _LoadingProgressIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(zipLoadingNotifierProvider);
    final loadingState = asyncState.value;

    final String label;
    if (loadingState == null) {
      label = '処理中...';
    } else {
      final processed = loadingState.processedImageCount;
      final total = loadingState.totalEntryCount;
      if (total == null) {
        label = '処理中... ($processed件処理済み)';
      } else {
        label = '$processed / $total';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13.0),
          ),
        ],
      ),
    );
  }
}
