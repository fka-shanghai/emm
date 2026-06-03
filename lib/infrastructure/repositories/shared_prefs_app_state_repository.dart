import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/interfaces/app_state_repository.dart';
import '../../domain/models/app_state.dart';
import '../../domain/models/book_list.dart';

/// SharedPreferences を使った AppStateRepository の実装。
///
/// キー `emm_app_state` に JSON 文字列として保存・読み込みする。
/// `version` フィールドによるマイグレーション処理を実装する。
/// 破損データはデフォルト状態で起動し、エラーをログ出力する。
class SharedPrefsAppStateRepository implements AppStateRepository {
  static const String _storageKey = 'emm_app_state';
  static const int _currentVersion = 1;

  /// デフォルトの AppState を生成する。
  ///
  /// 「デフォルト」という名前の BookList を1件含む。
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

  /// バージョンに応じたマイグレーション処理を適用する。
  ///
  /// 現在は version 1 のみサポート。将来のバージョンアップ時に
  /// ここにマイグレーションロジックを追加する。
  static Map<String, dynamic> _migrate(Map<String, dynamic> json) {
    final version = json['version'] as int? ?? 0;

    if (version == _currentVersion) {
      return json;
    }

    // version 0 → 1: version フィールドが存在しない古いデータへの対応
    // （将来のマイグレーションはここに追加する）
    if (version < _currentVersion) {
      // 現時点では version 1 が最初のバージョンのため、
      // version 0 のデータは破損データとして扱う
      throw FormatException(
        'Unsupported schema version: $version (current: $_currentVersion)',
      );
    }

    // version が現在より新しい場合も破損データとして扱う
    throw FormatException(
      'Future schema version: $version (current: $_currentVersion)',
    );
  }

  @override
  Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);

    // データが存在しない場合はデフォルト状態を返す
    if (jsonString == null) {
      return _createDefaultState();
    }

    try {
      final rawJson = jsonDecode(jsonString) as Map<String, dynamic>;
      final migratedJson = _migrate(rawJson);
      return AppState.fromJson(migratedJson);
    } on FormatException catch (e) {
      debugPrint(
        '[SharedPrefsAppStateRepository] JSON parse error: $e\n'
        'Falling back to default state.',
      );
      return _createDefaultState();
    } catch (e) {
      debugPrint(
        '[SharedPrefsAppStateRepository] Unexpected error loading state: $e\n'
        'Falling back to default state.',
      );
      return _createDefaultState();
    }
  }

  @override
  Future<void> save(AppState state) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(state.toJson());
    await prefs.setString(_storageKey, jsonString);
  }
}
