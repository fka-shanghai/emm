import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/app_config.dart';
import '../../domain/models/app_state.dart';

/// AppConfig の JSON シリアライズ・デシリアライズを担うクラス。
///
/// AppConfig_JSON_File スキーマ:
/// ```json
/// {
///   "version": 1,
///   "activeBookListId": "uuid-string",
///   "paneWidths": {
///     "leftPaneWidth": 200.0,
///     "rightPaneWidth": 220.0
///   },
///   "bookClassOptions": ["comic-book", "magazine", "cg-collection"]
/// }
/// ```
///
/// バージョン管理:
/// - version == currentVersion → そのままパース
/// - version < currentVersion  → マイグレーション処理を適用してパース
/// - version > currentVersion  → FormatException をスロー
class AppConfigJsonSerializer {
  const AppConfigJsonSerializer._();

  static const int currentVersion = 1;

  // ---------------------------------------------------------------------------
  // toJson
  // ---------------------------------------------------------------------------

  /// [config] を JSON マップに変換する。
  static Map<String, dynamic> toJson(AppConfig config) {
    return {
      'version': currentVersion,
      'activeBookListId': config.activeBookListId,
      'paneWidths': config.paneWidths.toJson(),
      'bookClassOptions': config.bookClassOptions,
    };
  }

  // ---------------------------------------------------------------------------
  // fromJson
  // ---------------------------------------------------------------------------

  /// JSON マップから [AppConfig] を復元する。
  ///
  /// 不正なフィールド（型不一致・必須フィールド欠落）がある場合は
  /// [FormatException] をスローする。
  /// version が現在バージョンより新しい場合も [FormatException] をスローする。
  ///
  /// `bookClassOptions` フィールドが欠落または空配列の場合は
  /// [AppConfig.defaultBookClassOptions] を使用する。
  static AppConfig fromJson(Map<String, dynamic> json) {
    // --- バージョンチェック ---
    final version = _requireInt(json, 'version');
    if (version > currentVersion) {
      throw FormatException('Future version: $version');
    }
    // version < currentVersion の場合はマイグレーションを適用する。
    // 現時点では v1 のみなのでそのままパースする。
    final migratedJson =
        version < currentVersion ? _migrate(json, version) : json;

    // --- 必須フィールドのパース ---
    final activeBookListId = _requireString(migratedJson, 'activeBookListId');

    // paneWidths フィールド
    final paneWidthsRaw = _requireMap(migratedJson, 'paneWidths');
    final PaneWidths paneWidths;
    try {
      paneWidths = PaneWidths.fromJson(paneWidthsRaw);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Failed to parse "paneWidths": $e');
    }

    // bookClassOptions フィールド（欠落時・空配列時はデフォルト値を使用）
    final List<String> bookClassOptions;
    if (!migratedJson.containsKey('bookClassOptions')) {
      // フィールド欠落（旧バージョンデータ） → デフォルト値を使用
      bookClassOptions = AppConfig.defaultBookClassOptions;
    } else {
      final raw = migratedJson['bookClassOptions'];
      if (raw is! List) {
        throw FormatException(
          'Field "bookClassOptions" must be a JSON array, got ${raw.runtimeType}',
        );
      }
      final parsed = raw.map((e) {
        if (e is! String) {
          throw FormatException(
            'Elements of "bookClassOptions" must be strings, got ${e.runtimeType}',
          );
        }
        return e;
      }).toList();
      // 空配列の場合 → デフォルト値を使用
      bookClassOptions =
          parsed.isEmpty ? AppConfig.defaultBookClassOptions : parsed;
    }

    return AppConfig(
      activeBookListId: activeBookListId,
      paneWidths: paneWidths,
      bookClassOptions: bookClassOptions,
    );
  }

  // ---------------------------------------------------------------------------
  // toPrettyJson
  // ---------------------------------------------------------------------------

  /// [config] を人間が読みやすいインデント付き JSON 文字列に変換する。
  ///
  /// `dart:convert` の [JsonEncoder.withIndent] を使用する。
  static String toPrettyJson(AppConfig config) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toJson(config));
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// マイグレーション処理。
  ///
  /// 現時点では v1 のみなのでそのまま返す。
  /// 将来バージョンが増えた場合はここに変換ロジックを追加する。
  static Map<String, dynamic> _migrate(
    Map<String, dynamic> json,
    int fromVersion,
  ) {
    // v1 が最初のバージョンのため、それより古いバージョンは存在しない想定。
    // 将来 v2 が追加された際は fromVersion に応じた変換を実装する。
    debugPrint(
      '[AppConfigJsonSerializer] Migrating from version $fromVersion to $currentVersion',
    );
    return json;
  }

  /// JSON マップから必須の int フィールドを取得する。
  static int _requireInt(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key)) {
      throw FormatException('Missing required field: "$key"');
    }
    final value = json[key];
    if (value is! int) {
      throw FormatException(
        'Field "$key" must be an int, got ${value.runtimeType}',
      );
    }
    return value;
  }

  /// JSON マップから必須の String フィールドを取得する。
  static String _requireString(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key)) {
      throw FormatException('Missing required field: "$key"');
    }
    final value = json[key];
    if (value is! String) {
      throw FormatException(
        'Field "$key" must be a String, got ${value.runtimeType}',
      );
    }
    return value;
  }

  /// JSON マップから必須の Map フィールドを取得する。
  static Map<String, dynamic> _requireMap(
    Map<String, dynamic> json,
    String key,
  ) {
    if (!json.containsKey(key)) {
      throw FormatException('Missing required field: "$key"');
    }
    final value = json[key];
    if (value is! Map) {
      throw FormatException(
        'Field "$key" must be a JSON object, got ${value.runtimeType}',
      );
    }
    return Map<String, dynamic>.from(value);
  }
}
