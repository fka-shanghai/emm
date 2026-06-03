import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/interfaces/zip_streaming_reader.dart';
import '../../domain/models/book.dart';
import '../../domain/models/cancellation_token.dart';
import '../../domain/models/image_entry.dart';
import '../../domain/models/zip_exceptions.dart';

/// ZIPファイルを `InputFileStream` + `ZipDecoder().decodeStream()` で
/// 逐次読み込みし、対応画像形式エントリを順次 `Stream<ImageEntry>` として提供する。
///
/// - 対応画像形式: JPEG (.jpg/.jpeg), PNG (.png), GIF (.gif), BMP (.bmp), WebP (.webp)
/// - 拡張子の大文字小文字は区別しない
/// - ZIPをディスクに展開せず、メモリ上で画像データを読み込む
/// - I/Oエラーが発生したエントリはスキップして継続する
/// - パスワード保護エントリ検出時は [PasswordProtectedZipException] をスローする
/// - ZIP破損時は [ZipCorruptedException] をスローする
///
/// Requirements: 1.1, 1.2, 4.1, 4.2, 5.1, 5.2, 5.4, 5.6
class ProgressiveZipBookContentReader implements ZipStreamingReader {
  const ProgressiveZipBookContentReader();

  /// 対応画像拡張子（小文字）
  static const _supportedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.bmp',
    '.webp',
  };

  @override
  Stream<ImageEntry> streamImages(
    Book book,
    CancellationToken cancelToken,
  ) async* {
    final inputStream = InputFileStream(book.path);
    try {
      final decoder = ZipDecoder();
      final archive = decoder.decodeStream(inputStream);

      // パスワード保護エントリのファイル名セットを事前に構築する
      // ZipFileHeader.generalPurposeBitFlag の bit 0 が 1 の場合はパスワード保護
      final encryptedNames = <String>{};
      for (final header in decoder.directory.fileHeaders) {
        if (header.generalPurposeBitFlag & 0x1 != 0) {
          encryptedNames.add(header.filename);
        }
      }

      for (final file in archive.files) {
        // キャンセルチェック
        if (cancelToken.isCancelled) return;

        // ディレクトリエントリはスキップ
        if (!file.isFile) continue;

        // 対応画像形式以外はスキップ
        final ext = _getExtension(file.name).toLowerCase();
        if (!_supportedExtensions.contains(ext)) continue;

        // パスワード保護チェック
        if (encryptedNames.contains(file.name)) {
          throw PasswordProtectedZipException();
        }

        // エントリのバイト列を取得する（I/Oエラー時はスキップ）
        Uint8List? bytes;
        try {
          bytes = file.readBytes();
        } catch (_) {
          // I/Oエラー: スキップして継続
          continue;
        }

        if (bytes == null) continue;

        yield ImageEntry(
          relativePath: file.name,
          source: ZipImageSource(bytes),
        );
      }
    } on ArchiveException catch (e) {
      throw ZipCorruptedException(e.message);
    } finally {
      await inputStream.close();
    }
  }

  @override
  Future<int?> getTotalEntryCount(Book book) async {
    // ZIPセントラルディレクトリを読んで総エントリ数を返す
    // decodeBytes(verify: false) でヘッダーのみ高速読み込みして files.length を返す
    try {
      final bytes = await File(book.path).readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes, verify: false);
      return archive.files.length;
    } catch (_) {
      return null;
    }
  }

  /// ファイルパスから拡張子を取得する（ドット含む）。
  ///
  /// 例: "image.JPG" → ".JPG"
  /// 例: "noext" → ""
  String _getExtension(String filePath) {
    final lastDot = filePath.lastIndexOf('.');
    final lastSep = filePath.lastIndexOf(RegExp(r'[/\\]'));
    if (lastDot < 0 || lastDot < lastSep) return '';
    return filePath.substring(lastDot);
  }
}
