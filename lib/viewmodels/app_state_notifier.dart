import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/interfaces/app_state_repository.dart';
import '../domain/models/app_state.dart';
import '../domain/models/book.dart';
import '../domain/models/book_list.dart';
import '../domain/models/book_meta.dart';
import '../domain/models/toc_entry.dart';
import '../domain/services/book_list_service.dart';
import '../domain/services/toc_service.dart';
import '../infrastructure/repositories/json_file_app_state_repository.dart';

/// AppStateRepository の Provider
///
/// JsonFileAppStateRepository を提供する。
/// Save_Directory（実行ファイルと同じディレクトリ配下の `booklists/`）に
/// JSON ファイルとして保存・読み込みを行う。
final appStateRepositoryProvider = Provider<AppStateRepository>((ref) {
  return JsonFileAppStateRepository();
});

/// アプリ全体の状態を管理する AsyncNotifierProvider
final appStateProvider =
    AsyncNotifierProvider<AppStateNotifier, AppState>(AppStateNotifier.new);

// ─────────────────────────────────────────────────────────────────────────────

/// パス不存在ブックの除去結果
class RemovedBooksResult {
  /// 除去されたブックのパス一覧
  final List<String> removedPaths;

  const RemovedBooksResult({required this.removedPaths});

  bool get hasRemovedBooks => removedPaths.isNotEmpty;
}

/// 起動時の状態復元結果
class StartupRestoreResult {
  /// パス不存在ブックの除去結果
  final RemovedBooksResult removedBooksResult;

  /// 永続化データが破損していてデフォルト状態で起動したかどうか
  final bool wasCorrupted;

  const StartupRestoreResult({
    required this.removedBooksResult,
    required this.wasCorrupted,
  });

  static const empty = StartupRestoreResult(
    removedBooksResult: RemovedBooksResult(removedPaths: []),
    wasCorrupted: false,
  );
}

/// アプリ全体の状態を管理する AsyncNotifier
class AppStateNotifier extends AsyncNotifier<AppState> {
  static const _uuid = Uuid();

  /// 起動時の状態復元結果（UI側でスナックバー表示に使用）
  StartupRestoreResult _startupRestoreResult = StartupRestoreResult.empty;

  StartupRestoreResult get startupRestoreResult => _startupRestoreResult;

  /// 後方互換性のため残す
  RemovedBooksResult get lastRemovedBooksResult =>
      _startupRestoreResult.removedBooksResult;

  @override
  Future<AppState> build() async {
    final repository = ref.read(appStateRepositoryProvider);

    AppState loadedState;
    bool wasCorrupted = false;

    try {
      loadedState = await repository.load();
    } catch (e) {
      // repository.load() が例外をスローした場合（通常は内部でキャッチされるが念のため）
      debugPrint('[AppStateNotifier] Failed to load state: $e');
      wasCorrupted = true;
      loadedState = _createDefaultState();
    }

    // パス不存在ブックを除去する
    final (cleanedState, removedPaths) = _removeNonExistentBooks(loadedState);
    _startupRestoreResult = StartupRestoreResult(
      removedBooksResult: RemovedBooksResult(removedPaths: removedPaths),
      wasCorrupted: wasCorrupted,
    );

    return cleanedState;
  }

  /// デフォルトの AppState を生成する（repository.load() が失敗した場合のフォールバック）
  static AppState _createDefaultState() {
    const uuid = Uuid();
    final defaultListId = uuid.v4();
    return AppState(
      bookLists: [
        BookList(
          id: defaultListId,
          name: 'デフォルト',
          books: const [],
        ),
      ],
      activeBookListId: defaultListId,
      tocMap: const {},
      paneWidths: const PaneWidths(),
    );
  }

  /// パス不存在ブックを除去し、除去後の AppState と除去されたパス一覧を返す
  (AppState, List<String>) _removeNonExistentBooks(AppState state) {
    final removedPaths = <String>[];
    final cleanedBookLists = <BookList>[];

    for (final bookList in state.bookLists) {
      final cleanedBooks = <Book>[];
      for (final book in bookList.books) {
        final exists = book.type == BookType.folder
            ? Directory(book.path).existsSync()
            : File(book.path).existsSync();
        if (exists) {
          cleanedBooks.add(book);
        } else {
          removedPaths.add(book.path);
        }
      }
      cleanedBookLists.add(bookList.copyWith(books: cleanedBooks));
    }

    if (removedPaths.isEmpty) {
      return (state, removedPaths);
    }

    // 除去後の tocMap からも存在しないブックのエントリを削除する
    final remainingBookIds = cleanedBookLists
        .expand((bl) => bl.books)
        .map((b) => b.id)
        .toSet();
    final cleanedTocMap = Map.fromEntries(
      state.tocMap.entries.where((e) => remainingBookIds.contains(e.key)),
    );

    final cleanedState = state.copyWith(
      bookLists: cleanedBookLists,
      tocMap: cleanedTocMap,
    );

    return (cleanedState, removedPaths);
  }

  /// 現在の state を repository に保存する
  Future<void> save() async {
    final currentState = state.value;
    if (currentState == null) return;
    final repository = ref.read(appStateRepositoryProvider);
    await repository.save(currentState);
  }

  // ─────────────────────────────────────────────
  // ブック管理メソッド
  // ─────────────────────────────────────────────

  /// 指定ブックリストにブックを追加して保存する
  Future<void> addBook(String bookListId, Book book) async {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedBookLists = currentState.bookLists.map((bl) {
      if (bl.id != bookListId) return bl;
      return bl.copyWith(books: [...bl.books, book]);
    }).toList();

    // bookMetaMap に新規 Book の ID をキーとして空の BookMeta を追加する
    final updatedMetaMap = {...currentState.bookMetaMap, book.id: const BookMeta()};
    final newState = currentState.copyWith(
      bookLists: updatedBookLists,
      bookMetaMap: updatedMetaMap,
    );
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// 指定ブックリストからブックを削除して保存する
  Future<void> removeBook(String bookListId, String bookId) async {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedBookLists = currentState.bookLists.map((bl) {
      if (bl.id != bookListId) return bl;
      return bl.copyWith(books: BookListService.removeBook(bl.books, bookId));
    }).toList();

    // bookMetaMap から削除した Book の ID を除去する
    final updatedMetaMap = Map<String, BookMeta>.from(currentState.bookMetaMap)
      ..remove(bookId);
    final newState = currentState.copyWith(
      bookLists: updatedBookLists,
      bookMetaMap: updatedMetaMap,
    );
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  // ─────────────────────────────────────────────
  // ブックリスト管理メソッド
  // ─────────────────────────────────────────────

  /// 新規ブックリストを追加して保存する
  Future<void> addBookList(String name) async {
    final currentState = state.value;
    if (currentState == null) return;

    final newBookList = BookList(
      id: _uuid.v4(),
      name: name,
      books: const [],
    );

    final newState = currentState.copyWith(
      bookLists: [...currentState.bookLists, newBookList],
      activeBookListId: newBookList.id,
    );
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// ブックリストを削除して保存する（最後の1件は削除不可）
  Future<void> removeBookList(String bookListId) async {
    final currentState = state.value;
    if (currentState == null) return;

    if (!BookListService.canDeleteBookList(currentState.bookLists)) return;

    final updatedBookLists =
        currentState.bookLists.where((bl) => bl.id != bookListId).toList();

    // アクティブブックリストが削除された場合は先頭を選択
    final newActiveId =
        currentState.activeBookListId == bookListId
            ? updatedBookLists.first.id
            : currentState.activeBookListId;

    // 削除されたブックリストに含まれるブックの tocMap エントリも削除
    final deletedBookIds =
        currentState.bookLists
            .where((bl) => bl.id == bookListId)
            .expand((bl) => bl.books)
            .map((b) => b.id)
            .toSet();
    final cleanedTocMap = Map.fromEntries(
      currentState.tocMap.entries
          .where((e) => !deletedBookIds.contains(e.key)),
    );

    final newState = currentState.copyWith(
      bookLists: updatedBookLists,
      activeBookListId: newActiveId,
      tocMap: cleanedTocMap,
    );
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// ブックリストの名前を変更して保存する
  Future<void> renameBookList(String bookListId, String newName) async {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedBookLists = currentState.bookLists.map((bl) {
      if (bl.id != bookListId) return bl;
      return bl.copyWith(name: newName);
    }).toList();

    final newState = currentState.copyWith(bookLists: updatedBookLists);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// アクティブブックリストを変更して保存する
  Future<void> setActiveBookList(String bookListId) async {
    final currentState = state.value;
    if (currentState == null) return;

    final newState = currentState.copyWith(activeBookListId: bookListId);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  // ─────────────────────────────────────────────
  // 目次管理メソッド
  // ─────────────────────────────────────────────

  /// 目次エントリを追加して保存する
  Future<void> addTocEntry(String bookId, TocEntry entry) async {
    final currentState = state.value;
    if (currentState == null) return;

    final currentList = currentState.tocMap[bookId] ?? [];
    final updatedList = TocService.insertTocEntry(currentList, entry);
    final updatedTocMap = {...currentState.tocMap, bookId: updatedList};

    final newState = currentState.copyWith(tocMap: updatedTocMap);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// 目次エントリを更新して保存する
  Future<void> updateTocEntry(String bookId, TocEntry entry) async {
    final currentState = state.value;
    if (currentState == null) return;

    final currentList = currentState.tocMap[bookId] ?? [];
    final updatedList =
        currentList.map((e) => e.id == entry.id ? entry : e).toList();
    final updatedTocMap = {...currentState.tocMap, bookId: updatedList};

    final newState = currentState.copyWith(tocMap: updatedTocMap);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  /// 目次エントリを削除して保存する
  Future<void> removeTocEntry(String bookId, String entryId) async {
    final currentState = state.value;
    if (currentState == null) return;

    final currentList = currentState.tocMap[bookId] ?? [];
    final updatedList = TocService.removeTocEntry(currentList, entryId);
    final updatedTocMap = {...currentState.tocMap, bookId: updatedList};

    final newState = currentState.copyWith(tocMap: updatedTocMap);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  // ─────────────────────────────────────────────
  // BookMeta 管理メソッド
  // ─────────────────────────────────────────────

  /// ブックのメタ情報を更新して保存する
  Future<void> updateBookMeta(String bookId, BookMeta meta) async {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedMetaMap = {...currentState.bookMetaMap, bookId: meta};
    final newState = currentState.copyWith(bookMetaMap: updatedMetaMap);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }

  // ─────────────────────────────────────────────
  // ペイン幅管理メソッド
  // ─────────────────────────────────────────────

  /// ペイン幅を更新して保存する
  Future<void> updatePaneWidths(PaneWidths paneWidths) async {
    final currentState = state.value;
    if (currentState == null) return;

    final newState = currentState.copyWith(paneWidths: paneWidths);
    state = AsyncData(newState);
    await ref.read(appStateRepositoryProvider).save(newState);
  }
}
