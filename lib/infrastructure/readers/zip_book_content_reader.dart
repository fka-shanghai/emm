import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/interfaces/book_content_reader.dart';
import '../../domain/models/book.dart';
import '../../domain/models/image_entry.dart';
import '../../domain/services/natural_sort_service.dart';

/// ZIPファイルが破損している場合にスローされる例外。
///
/// Requirements: 7.3
class ZipCorruptedException implements Exception {
  final String message;

  const ZipCorruptedException([this.message = 'ZIPファイルが破損しています']);

  @override
  String toString() => 'ZipCorruptedException: $message';
}

/// ZIPファイルをメモリ上で展開して画像エントリを収集する [BookContentReader] 実装。
///
/// - ZIPをディスクに展開せず、メモリ上で画像データを読み込む
/// - 対応画像形式: JPEG (.jpg/.jpeg), PNG (.png), GIF (.gif), BMP (.bmp), WebP (.webp)
/// - 拡張子の大文字小文字は区別しない
/// - 収集した画像は [NaturalSortService] でフォルダ優先・自然順にソートして返す
/// - ZIPが破損している場合は [ZipCorruptedException] をスローする
/// - I/Oエラーが発生した場合は該当エントリをスキップして次に進む
///
/// Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 5.3
class ZipBookContentReader implements BookContentReader {
  const ZipBookContentReader();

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
  Future<List<ImageEntry>> readImages(Book book) async {
    // ZIPブック以外は空リストを返す
    if (book.type != BookType.zip) {
      return [];
    }

    // ZIPファイルをバイト列として読み込む
    final zipFile = File(book.path);
    if (!await zipFile.exists()) {
      return [];
    }

    final bytes = await zipFile.readAsBytes();

    // ZIPをメモリ上で展開する（破損時は ZipCorruptedException をスロー）
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on ArchiveException catch (e) {
      throw ZipCorruptedException(e.message);
    } catch (e) {
      throw ZipCorruptedException('ZIPファイルが破損しています: $e');
    }

    final entries = <ImageEntry>[];

    for (final file in archive.files) {
      // ディレクトリエントリはスキップ
      if (!file.isFile) continue;

      final entryName = file.name;
      final ext = _getExtension(entryName).toLowerCase();

      // 対応画像形式以外はスキップ
      if (!_supportedExtensions.contains(ext)) continue;

      // エントリのバイト列を取得する（I/Oエラー時はスキップ）
      Uint8List? imageBytes;
      try {
        imageBytes = file.readBytes();
      } catch (_) {
        // I/Oエラーが発生した場合は該当エントリをスキップして次に進む
        // Requirements: 7.6
        continue;
      }

      if (imageBytes == null) continue;

      entries.add(
        ImageEntry(
          relativePath: entryName,
          source: ZipImageSource(imageBytes),
        ),
      );
    }

    // NaturalSortService でフォルダ優先・自然順にソートして返す
    // Requirements: 5.3
    return NaturalSortService.sort(entries);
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
