/// 全 Provider の定義ファイル
///
/// app_state_notifier.dart に定義された Provider を re-export し、
/// 派生 Provider をここで定義する。
/// 他のファイルはこのファイルを import することで全 Provider にアクセスできる。
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/app_config.dart';
import '../domain/models/app_state.dart';
import '../domain/models/book.dart';
import '../domain/models/book_list.dart';
import '../domain/models/book_meta.dart';
import '../domain/models/image_entry.dart';
import '../domain/models/meta_search_query.dart';
import '../domain/models/meta_search_result_item.dart';
import '../domain/models/toc_entry.dart';
import '../domain/services/book_meta_search_service.dart';
import '../infrastructure/readers/folder_book_content_reader.dart';
import '../infrastructure/readers/zip_book_content_reader.dart';
import 'app_state_notifier.dart';
import 'zip_loading_notifier.dart';

export 'app_state_notifier.dart'
    show
        appStateRepositoryProvider,
        appStateProvider,
        AppStateNotifier,
        RemovedBooksResult,
        StartupRestoreResult;
export 'zoom_notifier.dart' show zoomStateProvider, ZoomNotifier;
export 'input_bindings_notifier.dart'
    show inputBindingsProvider, InputBindingsNotifier;
export 'zip_loading_notifier.dart'
    show zipLoadingNotifierProvider, ZipLoadingNotifier;
export 'display_size_notifier.dart' show displaySizeProvider, DisplaySizeNotifier;

// ─────────────────────────────────────────────────────────────────────────────
// ブックリスト関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 全ブックリストの一覧を提供する Provider
///
/// appStateProvider から派生し、AppState.bookLists を返す。
/// AppState がロード中または失敗時は空リストを返す。
final bookListsProvider = Provider<List<BookList>>((ref) {
  final asyncState = ref.watch(appStateProvider);
  return asyncState.value?.bookLists ?? const [];
});

/// 選択中ブックリスト ID を管理する Notifier
///
/// appStateProvider の activeBookListId と同期する。
/// AppState がロード済みになったタイミングで初期値を設定する。
class ActiveBookListIdNotifier extends Notifier<String> {
  @override
  String build() {
    final asyncState = ref.watch(appStateProvider);
    return asyncState.value?.activeBookListId ?? '';
  }
}

/// 選択中ブックリスト ID を管理する NotifierProvider
final activeBookListIdProvider =
    NotifierProvider<ActiveBookListIdNotifier, String>(
  ActiveBookListIdNotifier.new,
);

/// 選択中ブックリストを提供する Provider
///
/// bookListsProvider と activeBookListIdProvider から派生する。
/// 対応するブックリストが見つからない場合は null を返す。
final activeBookListProvider = Provider<BookList?>((ref) {
  final bookLists = ref.watch(bookListsProvider);
  final activeId = ref.watch(activeBookListIdProvider);
  if (activeId.isEmpty) return null;
  try {
    return bookLists.firstWhere((bl) => bl.id == activeId);
  } catch (_) {
    return null;
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 一時ブック関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 画像ビューア領域へのドロップで作成される一時ブックを管理する Notifier
///
/// - 初期値は null（一時ブックなし）
/// - ブックリストには保存されない
/// - 永続ブックが選択されたとき（selectedBookIdProvider が非nullに変化）に null にリセットされる
///
/// Requirements: 1.6, 1.8
class TemporaryBookNotifier extends Notifier<Book?> {
  @override
  Book? build() => null;

  /// 一時ブックを設定する
  void setBook(Book? book) {
    state = book;
  }
}

/// 画像ビューア領域へのドロップで作成される一時ブックを管理する NotifierProvider
///
/// Requirements: 1.6, 1.8
final temporaryBookProvider = NotifierProvider<TemporaryBookNotifier, Book?>(
  TemporaryBookNotifier.new,
);

// ─────────────────────────────────────────────────────────────────────────────
// ブック選択関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 選択中ブック ID を管理する Notifier
///
/// null は未選択状態を表す。
/// 非nullのブックIDが選択されたとき、一時ブック（temporaryBookProvider）を自動的に null にリセットする。
class SelectedBookIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// 選択中ブック ID を更新する
  ///
  /// bookId が非null（永続ブックを選択）のとき、一時ブックを破棄する（Requirements: 1.8）。
  void select(String? bookId) {
    state = bookId;
    if (bookId != null) {
      // 永続ブックが選択されたので一時ブックを破棄する
      ref.read(temporaryBookProvider.notifier).setBook(null);
    }
  }
}

/// 選択中ブック ID を管理する NotifierProvider
final selectedBookIdProvider =
    NotifierProvider<SelectedBookIdNotifier, String?>(
  SelectedBookIdNotifier.new,
);

/// 選択中ブックを提供する Provider
///
/// activeBookListProvider と selectedBookIdProvider から派生する。
/// 対応するブックが見つからない場合は null を返す。
final selectedBookProvider = Provider<Book?>((ref) {
  final activeBookList = ref.watch(activeBookListProvider);
  final selectedBookId = ref.watch(selectedBookIdProvider);
  if (activeBookList == null || selectedBookId == null) return null;
  try {
    return activeBookList.books.firstWhere((b) => b.id == selectedBookId);
  } catch (_) {
    return null;
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 画像・ページ関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// ブック内の画像一覧を提供する FutureProvider.family
///
/// Book をキーとして、BookContentReader を使って画像一覧を取得する。
/// - `BookType.folder` の場合は `FolderBookContentReader` を使用する
/// - `BookType.zip` の場合は `ZipBookContentReader` を使用する
/// - ソート済みの `List<ImageEntry>` を返す（各 Reader がソート済みで返す設計）
/// - `ZipCorruptedException` が発生した場合はエラーとして伝播する
///
/// Requirements: 2.1, 2.2, 2.3, 2.4, 2.5
final bookImagesProvider =
    FutureProvider.family<List<ImageEntry>, Book>((ref, book) async {
  switch (book.type) {
    case BookType.folder:
      const reader = FolderBookContentReader();
      return reader.readImages(book);
    case BookType.zip:
      const reader = ZipBookContentReader();
      return reader.readImages(book);
  }
});

/// 現在表示中のページインデックスを管理する Notifier
///
/// 選択中ブック（selectedBookProvider）または一時ブック（temporaryBookProvider）が
/// 変わったときに自動的に 0 にリセットする。
///
/// Requirements: 2.1, 2.2, 2.3, 2.4, 2.5
class CurrentPageIndexNotifier extends Notifier<int> {
  @override
  int build() {
    // selectedBookProvider を監視し、ブックが切り替わったときにリセットする
    ref.watch(selectedBookProvider);
    // temporaryBookProvider を監視し、一時ブックが切り替わったときにもリセットする（Requirements: 1.6）
    ref.watch(temporaryBookProvider);
    return 0;
  }

  /// ページインデックスを更新する
  ///
  /// displaySizeProvider（表示サイズモード）は更新しない。
  /// ページ送り操作では表示サイズモードが維持される（Requirements: 11.6）。
  void setIndex(int index) {
    state = index;
  }

  /// [currentRelativePath] を使って [sortedImages] 内の新しいインデックスを特定する。
  ///
  /// [currentRelativePath] が null または [sortedImages] が空の場合は 0 にリセットする。
  /// [sortedImages] 内に [currentRelativePath] が見つからない場合も 0 にリセットする。
  void correctIndex(String? currentRelativePath, List<ImageEntry> sortedImages) {
    if (currentRelativePath == null || sortedImages.isEmpty) {
      state = 0;
      return;
    }
    final newIndex = sortedImages.indexWhere(
      (e) => e.relativePath == currentRelativePath,
    );
    state = newIndex >= 0 ? newIndex : 0;
  }
}

/// 現在表示中のページインデックスを管理する NotifierProvider
///
/// 初期値は 0。selectedBookProvider が変わると自動的に 0 にリセットされる。
final currentPageIndexProvider =
    NotifierProvider<CurrentPageIndexNotifier, int>(
  CurrentPageIndexNotifier.new,
);

/// 現在表示中の画像エントリを提供する Provider
///
/// zipLoadingNotifierProvider と currentPageIndexProvider から派生する。
/// - 選択中ブックも一時ブックもない場合は null を返す
/// - 画像一覧がロード中または失敗時は null を返す
/// - インデックスが範囲外の場合は null を返す
///
/// Requirements: 1.6, 1.9
final currentImageProvider = Provider<ImageEntry?>((ref) {
  // 永続ブック優先、null なら一時ブックを使用する（Requirements: 1.6, 1.9）
  final selectedBook = ref.watch(selectedBookProvider);
  final temporaryBook = ref.watch(temporaryBookProvider);
  if (selectedBook == null && temporaryBook == null) return null;

  final asyncState = ref.watch(zipLoadingNotifierProvider);
  final images = asyncState.value?.images;
  if (images == null || images.isEmpty) return null;

  final index = ref.watch(currentPageIndexProvider);
  if (index < 0 || index >= images.length) return null;

  return images[index];
});

// ─────────────────────────────────────────────────────────────────────────────
// 目次関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 選択中ブックの目次エントリ一覧を提供する Provider
///
/// appStateProvider と selectedBookIdProvider から派生する。
/// - 選択中ブックがない場合は空リストを返す
/// - AppState がロード中または失敗時は空リストを返す
///
/// Requirements: 8.5, 9.2, 9.3
final tocProvider = Provider<List<TocEntry>>((ref) {
  final asyncState = ref.watch(appStateProvider);
  final selectedBookId = ref.watch(selectedBookIdProvider);

  if (selectedBookId == null) return const [];
  final appState = asyncState.value;
  if (appState == null) return const [];

  return appState.tocMap[selectedBookId] ?? const [];
});

// ─────────────────────────────────────────────────────────────────────────────
// ペイン幅関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 左右ペイン幅を管理する Notifier
///
/// - 初期値は appStateProvider から読み込む（AppState がロード済みの場合）
/// - 未ロード時はデフォルト値 PaneWidths() を使用する
/// - 幅変更時は最小幅 100px でクランプする
/// - debounce(500ms) 後に AppStateNotifier.updatePaneWidths() で永続化する
///
/// Requirements: 8.6, 9.7, 9.8, 9.9
class PaneWidthsNotifier extends Notifier<PaneWidths> {
  static const double _minWidth = 100.0;
  static const Duration _debounceDuration = Duration(milliseconds: 500);

  Timer? _debounceTimer;

  @override
  PaneWidths build() {
    final asyncState = ref.watch(appStateProvider);
    return asyncState.value?.paneWidths ?? const PaneWidths();
  }

  /// 左ペイン幅を更新する（最小幅 100px でクランプ）
  void updateLeftWidth(double width) {
    final clamped = width < _minWidth ? _minWidth : width;
    state = state.copyWith(leftPaneWidth: clamped);
    _schedulePersist();
  }

  /// 右ペイン幅を更新する（最小幅 100px でクランプ）
  void updateRightWidth(double width) {
    final clamped = width < _minWidth ? _minWidth : width;
    state = state.copyWith(rightPaneWidth: clamped);
    _schedulePersist();
  }

  /// debounce(500ms) 後に永続化する
  void _schedulePersist() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      // Provider が破棄済みの場合は何もしない
      if (!ref.mounted) return;
      ref.read(appStateProvider.notifier).updatePaneWidths(state);
    });
  }
}

/// 左右ペイン幅を管理する NotifierProvider
final paneWidthsProvider = NotifierProvider<PaneWidthsNotifier, PaneWidths>(
  PaneWidthsNotifier.new,
);

// ─────────────────────────────────────────────────────────────────────────────
// サムネイル表示関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// サムネイル表示ON/OFFを管理する Notifier
///
/// 初期値は false（非表示）。toggle() でON/OFFを切り替える。
///
/// Requirements: 12.1
class ThumbnailVisibleNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// サムネイル表示状態をトグルする
  void toggle() {
    state = !state;
  }
}

/// サムネイル表示ON/OFFを管理する NotifierProvider（初期値: false）
///
/// Requirements: 12.1
final thumbnailVisibleProvider =
    NotifierProvider<ThumbnailVisibleNotifier, bool>(
  ThumbnailVisibleNotifier.new,
);

// ─────────────────────────────────────────────────────────────────────────────
// BookMeta 関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 全ブックの BookMeta マップを提供する Provider
///
/// appStateProvider から派生し、AppState.bookMetaMap を返す。
/// AppState がロード中または失敗時は空マップを返す。
///
/// Requirements: 7.4
final bookMetaMapProvider = Provider<Map<String, BookMeta>>((ref) {
  final asyncState = ref.watch(appStateProvider);
  return asyncState.value?.bookMetaMap ?? const {};
});

/// 選択中ブックの BookMeta を提供する Provider
///
/// bookMetaMapProvider と selectedBookIdProvider から派生する。
/// 選択中ブックがない場合、または BookMeta が登録されていない場合は null を返す。
///
/// Requirements: 7.4
final selectedBookMetaProvider = Provider<BookMeta?>((ref) {
  final bookMetaMap = ref.watch(bookMetaMapProvider);
  final selectedBookId = ref.watch(selectedBookIdProvider);
  if (selectedBookId == null) return null;
  return bookMetaMap[selectedBookId];
});

// ─────────────────────────────────────────────────────────────────────────────
// AppConfig 関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// アプリのグローバル設定を提供する Provider
///
/// appStateProvider から得られる情報（activeBookListId・paneWidths）を使い
/// AppConfig を構築する。bookClassOptions はデフォルト値を使用する。
/// AppState がロード中または失敗時はデフォルト値の AppConfig を返す。
///
/// Requirements: 7.4
final appConfigProvider = Provider<AppConfig>((ref) {
  final asyncState = ref.watch(appStateProvider);
  final appState = asyncState.value;
  if (appState == null) {
    return AppConfig(
      activeBookListId: '',
      paneWidths: const PaneWidths(),
    );
  }
  return AppConfig(
    activeBookListId: appState.activeBookListId,
    paneWidths: appState.paneWidths,
  );
});

/// ブック種別（class）の有効値リストを提供する Provider
///
/// appConfigProvider から派生し、AppConfig.bookClassOptions を返す。
/// BookMetaEditorDialog・MetaSearchPanel のドロップダウンで使用する。
///
/// Requirements: 7.4
final bookClassOptionsProvider = Provider<List<String>>((ref) {
  return ref.watch(appConfigProvider).bookClassOptions;
});

// ─────────────────────────────────────────────────────────────────────────────
// メタ情報検索関連 Provider
// ─────────────────────────────────────────────────────────────────────────────

/// 検索クエリの状態を管理する Notifier
///
/// MetaSearchPanel から検索クエリを受け取り、metaSearchResultProvider が
/// 自動的に再計算されるようにする。
///
/// Requirements: 4.4, 4.5, 4.9
class MetaSearchQueryNotifier extends Notifier<MetaSearchQuery> {
  @override
  MetaSearchQuery build() => const MetaSearchQuery();

  /// 検索クエリを更新する
  void update(MetaSearchQuery query) {
    state = query;
  }

  /// 検索クエリをリセットする（全フィールドを空にする）
  void reset() {
    state = const MetaSearchQuery();
  }
}

/// 検索クエリを管理する NotifierProvider
///
/// Requirements: 4.4, 4.5, 4.9
final metaSearchQueryProvider =
    NotifierProvider<MetaSearchQueryNotifier, MetaSearchQuery>(
  MetaSearchQueryNotifier.new,
);

/// メタ情報横断検索の結果を提供する Provider
///
/// bookListsProvider・bookMetaMapProvider・metaSearchQueryProvider から派生し、
/// BookMetaSearchService.search() を呼び出して結果を返す。
///
/// - 全フィールドが空の場合は全ブックを返す（Requirements: 4.9）
/// - 複数フィールドが指定された場合は AND 条件で評価する（Requirements: 4.5）
///
/// Requirements: 4.4, 4.5, 4.9
final metaSearchResultProvider = Provider<List<MetaSearchResultItem>>((ref) {
  final bookLists = ref.watch(bookListsProvider);
  final bookMetaMap = ref.watch(bookMetaMapProvider);
  final query = ref.watch(metaSearchQueryProvider);
  return BookMetaSearchService.search(bookLists, bookMetaMap, query);
});
