import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/interfaces/app_state_repository.dart';
import '../../domain/models/app_config.dart';
import '../../domain/models/app_state.dart';
import '../../domain/models/book_list.dart';
import '../../domain/models/book_meta.dart';
import '../../domain/models/toc_entry.dart';
import 'app_config_json_serializer.dart';
import 'book_list_json_serializer.dart';
import 'filenames_sanitizer.dart';
import 'shared_prefs_app_state_repository.dart';

/// JSON ファイルを使った [AppStateRepository] の実装。
///
/// - `app_config.json`：実行ファイルと同じディレクトリに保存（[_resolveAppConfigPath]）
/// - ブックリスト JSON：実行ファイルと同じディレクトリ配下の `booklists/` に保存（[_resolveSaveDirectory]）
///
/// [saveDirectoryOverride] を指定するとテスト時に保存先を差し替えられる。
class JsonFileAppStateRepository implements AppStateRepository {
  /// テスト時に保存先ディレクトリを差し替えるためのオーバーライド。
  /// null の場合は [_resolveSaveDirectory] で実行ファイルから決定する。
  final String? saveDirectoryOverride;

  static const String _appConfigFilename = 'app_config.json';

  /// shared_preferences の移行対象キー（[SharedPrefsAppStateRepository] と同じ）
  static const String _sharedPrefsKey = 'emm_app_state';

  JsonFileAppStateRepository({this.saveDirectoryOverride});

  // ---------------------------------------------------------------------------
  // _resolveSaveDirectory
  // ---------------------------------------------------------------------------

  /// Save_Directory のパスを解決する。
  ///
  /// [saveDirectoryOverride] が指定されている場合はそれを返す。
  /// それ以外は `Platform.resolvedExecutable` の親ディレクトリ配下の
  /// `booklists/` ディレクトリを返す。
  Future<String> _resolveSaveDirectory() async {
    if (saveDirectoryOverride != null) {
      return saveDirectoryOverride!;
    }
    final executablePath = Platform.resolvedExecutable;
    final executableDir = File(executablePath).parent.path;
    return '$executableDir${Platform.pathSeparator}booklists';
  }

  // ---------------------------------------------------------------------------
  // _resolveAppConfigPath
  // ---------------------------------------------------------------------------

  /// `app_config.json` のファイルパスを解決する。
  ///
  /// [saveDirectoryOverride] が指定されている場合はその親ディレクトリ（実行
  /// ファイルと同ディレクトリに相当）に `app_config.json` を配置する。
  /// それ以外は `Platform.resolvedExecutable` の親ディレクトリ（実行ファイルと
  /// 同じディレクトリ）に `app_config.json` を配置する。
  ///
  /// [_resolveSaveDirectory]（`booklists/` を返す）とは独立したメソッドである。
  Future<String> _resolveAppConfigPath() async {
    if (saveDirectoryOverride != null) {
      // テスト時はオーバーライドの親ディレクトリを使用する
      final overrideDir = Directory(saveDirectoryOverride!);
      final parentDir = overrideDir.parent.path;
      return '$parentDir${Platform.pathSeparator}$_appConfigFilename';
    }
    final executablePath = Platform.resolvedExecutable;
    final executableDir = File(executablePath).parent.path;
    return '$executableDir${Platform.pathSeparator}$_appConfigFilename';
  }

  // ---------------------------------------------------------------------------
  // load
  // ---------------------------------------------------------------------------

  @override
  Future<AppState> load() async {
    final saveDir = await _resolveSaveDirectory();
    final saveDirObj = Directory(saveDir);

    // Save_Directory 内に BookList JSON ファイルが存在するか確認する
    final jsonFilesExist = _hasBookListJsonFiles(saveDirObj);

    // JSONファイルが存在しない かつ shared_prefs にデータがある場合は移行する
    if (!jsonFilesExist) {
      final hasSharedPrefsData = await _hasSharedPrefsData();
      if (hasSharedPrefsData) {
        await _migrateFromSharedPrefs(saveDir);
      }
    }

    // Save_Directory 内の *.json ファイルを列挙（app_config.json を除く）
    final bookLists = <BookList>[];
    final tocMap = <String, List<TocEntry>>{};
    final bookMetaMap = <String, BookMeta>{};

    if (saveDirObj.existsSync()) {
      final jsonFiles = _listBookListJsonFiles(saveDirObj);

      for (final file in jsonFiles) {
        try {
          final content = file.readAsStringSync(encoding: utf8);
          final json = jsonDecode(content) as Map<String, dynamic>;
          final result = BookListJsonSerializer.fromJson(json);
          bookLists.add(result.bookList);
          tocMap.addAll(result.tocMap);
          bookMetaMap.addAll(result.metaMap);
        } on FormatException catch (e) {
          debugPrint(
            '[JsonFileAppStateRepository] Failed to parse ${file.path}: $e. Skipping.',
          );
        } catch (e) {
          debugPrint(
            '[JsonFileAppStateRepository] Unexpected error reading ${file.path}: $e. Skipping.',
          );
        }
      }
    }

    // ブックリストが 0 件の場合はデフォルト状態を返す
    if (bookLists.isEmpty) {
      return _createDefaultState();
    }

    // app_config.json が存在する場合はパースする
    String activeBookListId;
    PaneWidths paneWidths;

    final appConfigPath = await _resolveAppConfigPath();
    final appConfigFile = File(appConfigPath);
    if (appConfigFile.existsSync()) {
      try {
        final content = appConfigFile.readAsStringSync(encoding: utf8);
        final json = jsonDecode(content) as Map<String, dynamic>;
        final result = AppConfigJsonSerializer.fromJson(json);
        activeBookListId = result.activeBookListId;
        paneWidths = result.paneWidths;
      } on FormatException catch (e) {
        debugPrint(
          '[JsonFileAppStateRepository] Failed to parse $_appConfigFilename: $e. Using defaults.',
        );
        activeBookListId = bookLists.first.id;
        paneWidths = const PaneWidths();
      } catch (e) {
        debugPrint(
          '[JsonFileAppStateRepository] Unexpected error reading $_appConfigFilename: $e. Using defaults.',
        );
        activeBookListId = bookLists.first.id;
        paneWidths = const PaneWidths();
      }
    } else {
      // app_config.json が存在しない場合はデフォルト値を使用する
      activeBookListId = bookLists.first.id;
      paneWidths = const PaneWidths();
    }

    // activeBookListId が実際のブックリストに存在しない場合は最初のIDを使用する
    final validIds = bookLists.map((bl) => bl.id).toSet();
    if (!validIds.contains(activeBookListId)) {
      activeBookListId = bookLists.first.id;
    }

    return AppState(
      bookLists: bookLists,
      activeBookListId: activeBookListId,
      tocMap: tocMap,
      bookMetaMap: bookMetaMap,
      paneWidths: paneWidths,
    );
  }

  // ---------------------------------------------------------------------------
  // save
  // ---------------------------------------------------------------------------

  @override
  Future<void> save(AppState state) async {
    final saveDir = await _resolveSaveDirectory();

    // Save_Directory が存在しない場合は自動作成する
    final saveDirObj = Directory(saveDir);
    if (!saveDirObj.existsSync()) {
      try {
        saveDirObj.createSync(recursive: true);
      } catch (e) {
        debugPrint(
          '[JsonFileAppStateRepository] Failed to create save directory "$saveDir": $e',
        );
        return;
      }
    }

    // 各 BookList を JSON ファイルに書き込む
    for (final bookList in state.bookLists) {
      final filename = FilenamesSanitizer.sanitize(bookList.name);
      final filePath = '$saveDir${Platform.pathSeparator}$filename.json';
      try {
        // tocMap・metaMap から該当ブックリストのブック ID に対応するエントリのみを抽出する
        final bookIds = bookList.books.map((b) => b.id).toSet();
        final filteredTocMap = Map.fromEntries(
          state.tocMap.entries.where((e) => bookIds.contains(e.key)),
        );
        final filteredMetaMap = Map.fromEntries(
          state.bookMetaMap.entries.where((e) => bookIds.contains(e.key)),
        );
        final jsonStr = BookListJsonSerializer.toPrettyJson(
          bookList,
          filteredTocMap,
          filteredMetaMap,
        );
        File(filePath).writeAsStringSync(jsonStr, encoding: utf8);
      } catch (e) {
        debugPrint(
          '[JsonFileAppStateRepository] Failed to write "$filePath": $e',
        );
        // 書き込み失敗時はエラーログを出力してアプリ動作を継続する
      }
    }

    // app_config.json を書き込む
    final appConfigPath = await _resolveAppConfigPath();
    try {
      final appConfig = AppConfig(
        activeBookListId: state.activeBookListId,
        paneWidths: state.paneWidths,
      );
      final jsonStr = AppConfigJsonSerializer.toPrettyJson(appConfig);
      File(appConfigPath).writeAsStringSync(jsonStr, encoding: utf8);
    } catch (e) {
      debugPrint(
        '[JsonFileAppStateRepository] Failed to write "$appConfigPath": $e',
      );
      // 書き込み失敗時はエラーログを出力してアプリ動作を継続する
    }
  }

  // ---------------------------------------------------------------------------
  // _migrateFromSharedPrefs
  // ---------------------------------------------------------------------------

  /// shared_preferences からのデータ移行処理。
  ///
  /// [SharedPrefsAppStateRepository.load] でデータを読み込み、[save] で
  /// JSON ファイルに書き出した後、shared_preferences のデータを削除する。
  /// 移行中にエラーが発生した場合はログを出力して処理を中断する（呼び出し元が
  /// デフォルト状態にフォールバックする）。
  Future<void> _migrateFromSharedPrefs(String saveDir) async {
    debugPrint(
      '[JsonFileAppStateRepository] Migrating data from shared_preferences to JSON files...',
    );
    try {
      // shared_preferences からデータを読み込む
      final sharedPrefsRepo = SharedPrefsAppStateRepository();
      final state = await sharedPrefsRepo.load();

      // 読み込んだ状態を JSON ファイルに書き出す
      await save(state);

      // 移行完了後に shared_preferences のデータを削除する
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sharedPrefsKey);

      debugPrint(
        '[JsonFileAppStateRepository] Migration from shared_preferences completed successfully.',
      );
    } catch (e) {
      debugPrint(
        '[JsonFileAppStateRepository] Error during migration from shared_preferences: $e\n'
        'Falling back to default state.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Save_Directory 内に BookList JSON ファイル（app_config.json を除く）が
  /// 存在するかどうかを確認する。
  bool _hasBookListJsonFiles(Directory dir) {
    if (!dir.existsSync()) return false;
    return _listBookListJsonFiles(dir).isNotEmpty;
  }

  /// Save_Directory 内の BookList JSON ファイル（app_config.json を除く）を列挙する。
  List<File> _listBookListJsonFiles(Directory dir) {
    if (!dir.existsSync()) return [];
    return dir
        .listSync()
        .whereType<File>()
        .where(
          (f) =>
              f.path.endsWith('.json') &&
              !f.path.endsWith(_appConfigFilename),
        )
        .toList();
  }

  /// shared_preferences に移行対象のデータが存在するかどうかを確認する。
  Future<bool> _hasSharedPrefsData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_sharedPrefsKey);
    } catch (e) {
      debugPrint(
        '[JsonFileAppStateRepository] Error checking shared_prefs: $e',
      );
      return false;
    }
  }

  /// デフォルトの [AppState] を生成する。
  ///
  /// 「デフォルト」という名前の [BookList] を1件含む。
  static AppState _createDefaultState() {
    const uuid = Uuid();
    final defaultListId = uuid.v4();
    final defaultBookList = BookList(
      id: defaultListId,
      name: 'デフォルト',
      books: const [],
    );
    return AppState(
      bookLists: [defaultBookList],
      activeBookListId: defaultListId,
      tocMap: const {},
      paneWidths: const PaneWidths(),
    );
  }
}
