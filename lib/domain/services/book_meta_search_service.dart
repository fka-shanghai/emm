import '../models/book_list.dart';
import '../models/book_meta.dart';
import '../models/meta_search_query.dart';
import '../models/meta_search_result_item.dart';

/// メタ情報横断検索のドメインサービス（純粋関数のみ）
class BookMetaSearchService {
  /// 全ブックリストを横断してクエリにヒットするブックを返す
  ///
  /// - query の全フィールドが空の場合はすべてのブックを返す
  /// - 複数フィールドが指定された場合は AND 条件で評価する
  static List<MetaSearchResultItem> search(
    List<BookList> bookLists,
    Map<String, BookMeta> metaMap,
    MetaSearchQuery query,
  ) {
    final results = <MetaSearchResultItem>[];
    for (final bookList in bookLists) {
      for (final book in bookList.books) {
        final meta = metaMap[book.id] ?? const BookMeta();
        if (matches(meta, query)) {
          results.add(MetaSearchResultItem(
            book: book,
            bookList: bookList,
            meta: meta,
          ));
        }
      }
    }
    return results;
  }

  /// 1件の BookMeta がクエリ条件を満たすか評価する純粋関数
  static bool matches(BookMeta meta, MetaSearchQuery query) {
    if (query.isEmpty) {
      return true;
    }
    if (query.author.isNotEmpty &&
        !_containsIgnoreCase(meta.author, query.author)) {
      return false;
    }
    if (query.tags.isNotEmpty && !_tagsMatch(meta.tags, query.tags)) {
      return false;
    }
    if (query.issue.isNotEmpty &&
        !_containsIgnoreCase(meta.issue, query.issue)) {
      return false;
    }
    if (query.clazz.isNotEmpty &&
        meta.clazz.toLowerCase() != query.clazz.toLowerCase()) {
      return false;
    }
    if (query.series.isNotEmpty &&
        !_containsIgnoreCase(meta.series, query.series)) {
      return false;
    }
    return true;
  }

  /// 大文字小文字区別なしの部分一致
  static bool _containsIgnoreCase(String value, String query) =>
      value.toLowerCase().contains(query.toLowerCase());

  /// tagsフィールドのカンマ区切り分割後、いずれか1要素に部分一致
  static bool _tagsMatch(String tags, String query) {
    if (tags.isEmpty) return false;
    final lowerQuery = query.toLowerCase();
    return tags.split(',').any(
          (tag) => tag.trim().toLowerCase().contains(lowerQuery),
        );
  }
}
