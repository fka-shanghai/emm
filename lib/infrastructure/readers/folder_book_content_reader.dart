import 'dart:io';

import '../../domain/interfaces/book_content_reader.dart';
import '../../domain/models/book.dart';
import '../../domain/models/image_entry.dart';
import '../../domain/services/natural_sort_service.dart';

/// フォルダを再帰的に走査して画像エントリを収集する [BookContentReader] 実装。
///
/// - 対応画像形式: JPEG (.jpg/.jpeg), PNG (.png), GIF (.gif), BMP (.bmp), WebP (.webp)
/// - 拡張子の大文字小文字は区別しない
/// - 収集した画像は [NaturalSortService] でフォルダ優先・自然順にソートして返す
///
/// Requirements: 5.1, 5.2, 2.6
class FolderBookContentReader implements BookContentReader {
  const FolderBookContentReader();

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
    // フォルダ以外のブックは空リストを返す
    if (book.type != BookType.folder) {
      return [];
    }

    final rootDir = Directory(book.path);

    // フォルダが存在しない場合は空リストを返す
    if (!await rootDir.exists()) {
      return [];
    }

    final entries = <ImageEntry>[];

    // フォルダを再帰的に走査する
    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;

      final filePath = entity.path;
      final ext = _getExtension(filePath).toLowerCase();

      if (!_supportedExtensions.contains(ext)) continue;

      // ブックルートからの相対パスを計算する
      final relativePath = _computeRelativePath(book.path, filePath);

      entries.add(
        ImageEntry(
          relativePath: relativePath,
          source: FileImageSource(filePath),
        ),
      );
    }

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

  /// [rootPath] を基準とした [filePath] の相対パスを計算する。
  ///
  /// パス区切り文字はプラットフォームに依存するが、
  /// [NaturalSortService] は `/` と `\` の両方に対応している。
  String _computeRelativePath(String rootPath, String filePath) {
    // rootPath の末尾にセパレーターがない場合は追加する
    final separator = rootPath.contains('\\') ? '\\' : '/';
    final root = rootPath.endsWith(separator) || rootPath.endsWith('/')
        ? rootPath
        : '$rootPath$separator';

    if (filePath.startsWith(root)) {
      return filePath.substring(root.length);
    }

    // フォールバック: ファイル名のみを返す
    final lastSep = filePath.lastIndexOf(RegExp(r'[/\\]'));
    return lastSep >= 0 ? filePath.substring(lastSep + 1) : filePath;
  }
}
