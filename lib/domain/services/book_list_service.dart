import '../models/book.dart';
import '../models/book_list.dart';

/// ブックリストサービス
///
/// ブックおよびブックリストの操作に関する純粋関数を提供する。
/// ステートレスな静的メソッドとして実装し、副作用を持たない。
class BookListService {
  BookListService._();

  /// 指定した ID のブックをリストから削除する。
  ///
  /// [books] 現在のブックリスト
  /// [bookId] 削除するブックの ID
  ///
  /// 新しいリストを返す（元のリストは変更しない）。
  /// 指定した ID が存在しない場合は元のリストと同じ内容のリストを返す。
  static List<Book> removeBook(List<Book> books, String bookId) {
    return books.where((b) => b.id != bookId).toList();
  }

  /// ブックリストコレクションが削除可能かどうかを返す。
  ///
  /// [bookLists] 現在のブックリストコレクション
  ///
  /// ブックリストが2件以上ある場合のみ `true` を返す。
  /// 最後の1件は削除できないため、1件以下の場合は `false` を返す。
  static bool canDeleteBookList(List<BookList> bookLists) {
    return bookLists.length > 1;
  }
}
