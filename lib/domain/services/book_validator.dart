import 'dart:io';

import '../models/book.dart';

/// ブックバリデーションの結果を表すsealed class
sealed class BookValidationResult {}

/// 有効なブック（フォルダまたはZIP）
class ValidBook extends BookValidationResult {
  final BookType type;
  ValidBook(this.type);
}

/// 非対応ファイル（フォルダでもZIPでもない）
class InvalidBook extends BookValidationResult {
  final String path;
  InvalidBook(this.path);
}

/// ブックバリデーションサービス
///
/// ドロップされたパスをフォルダ/ZIP/非対応に分類する純粋関数を提供する。
/// ステートレスな静的メソッドとして実装する。
class BookValidator {
  BookValidator._();

  /// パスをバリデートし、ブックの種類を返す。
  ///
  /// [path] バリデート対象のフルパス
  ///
  /// - フォルダ（ディレクトリ）の場合: [ValidBook] with [BookType.folder]
  /// - ZIPファイル（拡張子 .zip、大文字小文字区別なし）の場合: [ValidBook] with [BookType.zip]
  /// - それ以外の場合: [InvalidBook]
  static BookValidationResult validate(String path) {
    if (Directory(path).existsSync()) {
      return ValidBook(BookType.folder);
    }
    if (path.toLowerCase().endsWith('.zip')) {
      return ValidBook(BookType.zip);
    }
    return InvalidBook(path);
  }

  /// パスがフォルダかどうかを返す。
  static bool isFolder(String path) => Directory(path).existsSync();

  /// パスがZIPファイルかどうかを返す（拡張子のみで判定、大文字小文字区別なし）。
  static bool isZip(String path) => path.toLowerCase().endsWith('.zip');

  /// パスが有効なブック（フォルダまたはZIP）かどうかを返す。
  static bool isValid(String path) => isFolder(path) || isZip(path);
}
