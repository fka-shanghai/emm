/// ブックコンテンツ（画像エントリ一覧）を取得する抽象インターフェース。
///
/// フォルダブック用の [FolderBookContentReader] と
/// ZIPブック用の [ZipBookContentReader] が実装を提供する。
import '../models/book.dart';
import '../models/image_entry.dart';

/// ブックのコンテンツ（画像パス一覧）を提供する抽象
abstract class BookContentReader {
  /// ブック内の画像エントリ一覧を返す（自然順ソート済み）
  Future<List<ImageEntry>> readImages(Book book);
}
