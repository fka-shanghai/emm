/// ZIPファイルのプログレッシブ（逐次）読み込みを行う抽象インターフェース。
///
/// 具体的な実装は [ProgressiveZipBookContentReader] が提供する。
import '../models/book.dart';
import '../models/cancellation_token.dart';
import '../models/image_entry.dart';

/// ZIPファイルを逐次読み込みして画像エントリをストリームとして提供する抽象
abstract class ZipStreamingReader {
  /// ZIPファイルのエントリを先頭から順に1件ずつ非同期ストリームとして提供する。
  ///
  /// - 対応画像形式のエントリのみを発行する
  /// - ZIPローカルファイルヘッダーの物理的な出現順で発行する
  /// - [cancelToken] がキャンセルされた場合はストリームを閉じる
  /// - ZIPが破損している場合は [ZipCorruptedException] をストリームエラーとして発行する
  /// - I/Oエラーが発生したエントリはスキップして継続する
  Stream<ImageEntry> streamImages(Book book, CancellationToken cancelToken);

  /// ZIPセントラルディレクトリから総エントリ数を取得する。
  ///
  /// ストリーミング開始前に呼び出してプログレス表示の分母を取得する。
  /// 取得に失敗した場合は null を返す。
  Future<int?> getTotalEntryCount(Book book);
}
