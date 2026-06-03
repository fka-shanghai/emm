/// ブックのサムネイル画像を生成する抽象インターフェース。
///
/// 具体的な実装は [ImageThumbnailProvider] が提供する。
import 'dart:typed_data';

import '../models/book.dart';

/// サムネイル生成の抽象
abstract class ThumbnailProvider {
  /// ブックのサムネイル画像バイト列を返す。生成失敗時は null を返す
  Future<Uint8List?> getThumbnail(Book book);
}
