import 'package:flutter/foundation.dart';

import 'book.dart';
import 'book_list.dart';
import 'book_meta.dart';

/// 検索結果の1件
@immutable
class MetaSearchResultItem {
  final Book book;
  final BookList bookList;
  final BookMeta meta;

  const MetaSearchResultItem({
    required this.book,
    required this.bookList,
    required this.meta,
  });
}
