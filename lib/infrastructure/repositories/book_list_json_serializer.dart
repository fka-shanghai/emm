import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/book.dart';
import '../../domain/models/book_list.dart';
import '../../domain/models/book_meta.dart';
import '../../domain/models/toc_entry.dart';

/// BookList と tocMap、metaMap の JSON シリアライズ・デシリアライズを担うクラス。
///
/// BookList_JSON_File スキーマ:
/// ```json
/// {
///   "version": 1,
///   "id": "uuid-string",
///   "name": "デフォルト",
///   "books": [...],
///   "tocMap": { "book-uuid": [...] },
///   "metaMap": { "book-uuid": { "author": "", ... } }
/// }
/// ```
///
/// バージョン管理:
/// - version == currentVersion → そのままパース
/// - version < currentVersion  → マイグレーション処理を適用してパース
/// - version > currentVersion  → FormatException をスロー
class BookListJsonSerializer {
  const BookListJsonSerializer._();

  static const int currentVersion = 1;

  // ---------------------------------------------------------------------------
  // toJson
  // ---------------------------------------------------------------------------

  /// [bookList]、[tocMap]、[metaMap] を JSON マップに変換する。
  ///
  /// [tocMap] および [metaMap] には全ブックリストのデータが含まれていてもよい。
  /// このメソッドは [bookList] に属するブック ID のエントリのみを出力する。
  static Map<String, dynamic> toJson(
    BookList bookList,
    Map<String, List<TocEntry>> tocMap,
    Map<String, BookMeta> metaMap,
  ) {
    // bookList に属するブック ID のみ tocMap・metaMap から抽出する
    final bookIds = bookList.books.map((b) => b.id).toSet();
    final filteredTocMap = Map.fromEntries(
      tocMap.entries.where((e) => bookIds.contains(e.key)),
    );
    final filteredMetaMap = Map.fromEntries(
      metaMap.entries.where((e) => bookIds.contains(e.key)),
    );

    return {
      'version': currentVersion,
      'id': bookList.id,
      'name': bookList.name,
      'books': bookList.books.map((b) => b.toJson()).toList(),
      'tocMap': filteredTocMap.map(
        (bookId, entries) => MapEntry(
          bookId,
          entries.map((e) => e.toJson()).toList(),
        ),
      ),
      'metaMap': filteredMetaMap.map(
        (bookId, meta) => MapEntry(bookId, meta.toJson()),
      ),
    };
  }

  // ---------------------------------------------------------------------------
  // fromJson
  // ---------------------------------------------------------------------------

  /// JSON マップから [BookList]、tocMap、metaMap を復元する。
  ///
  /// 不正なフィールド（型不一致・必須フィールド欠落）がある場合は
  /// [FormatException] をスローする。
  /// version が現在バージョンより新しい場合も [FormatException] をスローする。
  /// metaMap キーが存在しない場合（旧データ）は空マップを返す（後方互換）。
  static ({
    BookList bookList,
    Map<String, List<TocEntry>> tocMap,
    Map<String, BookMeta> metaMap,
  }) fromJson(
    Map<String, dynamic> json,
  ) {
    // --- バージョンチェック ---
    final version = _requireInt(json, 'version');
    if (version > currentVersion) {
      throw FormatException('Future version: $version');
    }
    // version < currentVersion の場合はマイグレーションを適用する。
    // 現時点では v1 のみなのでそのままパースする。
    final migratedJson = version < currentVersion ? _migrate(json, version) : json;

    // --- 必須フィールドのパース ---
    final id = _requireString(migratedJson, 'id');
    final name = _requireString(migratedJson, 'name');

    // books フィールド
    final booksRaw = _requireList(migratedJson, 'books');
    final books = <Book>[];
    for (var i = 0; i < booksRaw.length; i++) {
      final bookJson = booksRaw[i];
      if (bookJson is! Map<String, dynamic>) {
        throw FormatException(
          'books[$i] must be a JSON object, got ${bookJson.runtimeType}',
        );
      }
      try {
        books.add(_bookFromJson(bookJson));
      } on FormatException {
        rethrow;
      } catch (e) {
        throw FormatException('Failed to parse books[$i]: $e');
      }
    }

    // tocMap フィールド
    final tocMapRaw = _requireMap(migratedJson, 'tocMap');
    final tocMap = <String, List<TocEntry>>{};
    for (final entry in tocMapRaw.entries) {
      final bookId = entry.key;
      final entriesRaw = entry.value;
      if (entriesRaw is! List) {
        throw FormatException(
          'tocMap["$bookId"] must be a JSON array, got ${entriesRaw.runtimeType}',
        );
      }
      final tocEntries = <TocEntry>[];
      for (var i = 0; i < entriesRaw.length; i++) {
        final tocJson = entriesRaw[i];
        if (tocJson is! Map<String, dynamic>) {
          throw FormatException(
            'tocMap["$bookId"][$i] must be a JSON object, got ${tocJson.runtimeType}',
          );
        }
        try {
          tocEntries.add(_tocEntryFromJson(tocJson));
        } on FormatException {
          rethrow;
        } catch (e) {
          throw FormatException('Failed to parse tocMap["$bookId"][$i]: $e');
        }
      }
      tocMap[bookId] = tocEntries;
    }

    // metaMap フィールド（オプショナル: 旧データには存在しない場合がある）
    final metaMap = <String, BookMeta>{};
    final bookIdSet = books.map((b) => b.id).toSet();
    if (migratedJson.containsKey('metaMap')) {
      final metaMapRaw = migratedJson['metaMap'];
      if (metaMapRaw is! Map) {
        throw FormatException(
          'Field "metaMap" must be a JSON object, got ${metaMapRaw.runtimeType}',
        );
      }
      for (final entry in Map<String, dynamic>.from(metaMapRaw).entries) {
        final bookId = entry.key;
        // 対応する Book が存在しないエントリはスキップ
        if (!bookIdSet.contains(bookId)) continue;
        final metaJson = entry.value;
        if (metaJson is! Map<String, dynamic>) continue;
        try {
          metaMap[bookId] = BookMeta.fromJson(metaJson);
        } catch (_) {
          // フィールド型不一致など: 該当エントリを空 BookMeta で補完して継続
          metaMap[bookId] = const BookMeta();
        }
      }
    }
    // metaMap キーが存在しない場合（旧データ）: 全 Book の BookMeta を空で補完
    if (!migratedJson.containsKey('metaMap')) {
      for (final book in books) {
        metaMap[book.id] = const BookMeta();
      }
    }

    final bookList = BookList(id: id, name: name, books: books);
    return (bookList: bookList, tocMap: tocMap, metaMap: metaMap);
  }

  // ---------------------------------------------------------------------------
  // toPrettyJson
  // ---------------------------------------------------------------------------

  /// [bookList]、[tocMap]、[metaMap] を人間が読みやすいインデント付き JSON 文字列に変換する。
  ///
  /// `dart:convert` の [JsonEncoder.withIndent] を使用する。
  static String toPrettyJson(
    BookList bookList,
    Map<String, List<TocEntry>> tocMap, [
    Map<String, BookMeta> metaMap = const {},
  ]) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toJson(bookList, tocMap, metaMap));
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
      '[BookListJsonSerializer] Migrating from version $fromVersion to $currentVersion',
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

  /// JSON マップから必須の List フィールドを取得する。
  static List<dynamic> _requireList(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key)) {
      throw FormatException('Missing required field: "$key"');
    }
    final value = json[key];
    if (value is! List) {
      throw FormatException(
        'Field "$key" must be a JSON array, got ${value.runtimeType}',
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

  /// JSON マップから [Book] を復元する（型チェック付き）。
  static Book _bookFromJson(Map<String, dynamic> json) {
    final id = _requireString(json, 'id');
    final path = _requireString(json, 'path');
    final typeStr = _requireString(json, 'type');
    final displayName = _requireString(json, 'displayName');
    final addedAtStr = _requireString(json, 'addedAt');

    final BookType type;
    try {
      type = BookType.values.byName(typeStr);
    } catch (_) {
      throw FormatException(
        'Field "type" has invalid value: "$typeStr". '
        'Expected one of: ${BookType.values.map((e) => e.name).join(', ')}',
      );
    }

    final DateTime addedAt;
    try {
      addedAt = DateTime.parse(addedAtStr);
    } catch (_) {
      throw FormatException(
        'Field "addedAt" is not a valid ISO 8601 date: "$addedAtStr"',
      );
    }

    return Book(
      id: id,
      path: path,
      type: type,
      displayName: displayName,
      addedAt: addedAt,
    );
  }

  /// JSON マップから [TocEntry] を復元する（型チェック付き）。
  static TocEntry _tocEntryFromJson(Map<String, dynamic> json) {
    final id = _requireString(json, 'id');
    final pageIndex = _requireInt(json, 'pageIndex');
    final title = _requireString(json, 'title');

    return TocEntry(id: id, pageIndex: pageIndex, title: title);
  }
}
