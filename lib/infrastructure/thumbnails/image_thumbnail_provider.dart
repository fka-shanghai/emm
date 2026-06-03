import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/interfaces/book_content_reader.dart';
import '../../domain/interfaces/thumbnail_provider.dart';
import '../../domain/models/book.dart';
import '../../domain/models/image_entry.dart';

/// ブックの先頭画像から最大128×128ピクセルのサムネイルを生成する [ThumbnailProvider] 実装。
///
/// - ブックの先頭画像（自然順ソート済みの最初のエントリ）を使用する
/// - アスペクト比を維持したまま最大128×128ピクセルにリサイズする
/// - サムネイル生成に失敗した場合は null を返す
///
/// Requirements: 4.1, 4.3
class ImageThumbnailProvider implements ThumbnailProvider {
  final BookContentReader _reader;

  /// サムネイルの最大サイズ（ピクセル）
  static const int _maxSize = 128;

  const ImageThumbnailProvider(this._reader);

  @override
  Future<Uint8List?> getThumbnail(Book book) async {
    try {
      // ブックの画像一覧を取得する（自然順ソート済み）
      final images = await _reader.readImages(book);
      if (images.isEmpty) return null;

      // 先頭画像のバイト列を取得する
      final firstImage = images.first;
      final imageBytes = await _loadImageBytes(firstImage);
      if (imageBytes == null) return null;

      // 画像をデコードする
      final codec = await ui.instantiateImageCodec(imageBytes);
      final frameInfo = await codec.getNextFrame();
      final originalImage = frameInfo.image;

      // リサイズ後のサイズを計算する（アスペクト比維持）
      final (targetWidth, targetHeight) = _computeTargetSize(
        originalImage.width,
        originalImage.height,
      );

      // リサイズする
      final resizedCodec = await ui.instantiateImageCodec(
        imageBytes,
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      final resizedFrame = await resizedCodec.getNextFrame();
      final resizedImage = resizedFrame.image;

      // PNG バイト列として返す
      final byteData = await resizedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );

      // リソースを解放する
      originalImage.dispose();
      resizedImage.dispose();

      return byteData?.buffer.asUint8List();
    } catch (_) {
      // 全ての例外をキャッチして null を返す（Requirements: 4.3）
      return null;
    }
  }

  /// 画像エントリからバイト列を読み込む。
  ///
  /// - [FileImageSource] の場合はファイルから読み込む
  /// - [ZipImageSource] の場合はバイト列をそのまま返す
  Future<Uint8List?> _loadImageBytes(ImageEntry entry) async {
    final source = entry.source;
    return switch (source) {
      FileImageSource() => await _readFileBytes(source.absolutePath),
      ZipImageSource() => source.bytes,
    };
  }

  /// ファイルパスからバイト列を読み込む。
  Future<Uint8List?> _readFileBytes(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  }

  /// アスペクト比を維持しながら最大 [_maxSize] × [_maxSize] に収まるサイズを計算する。
  (int width, int height) _computeTargetSize(int originalWidth, int originalHeight) {
    if (originalWidth <= 0 || originalHeight <= 0) {
      return (_maxSize, _maxSize);
    }

    if (originalWidth <= _maxSize && originalHeight <= _maxSize) {
      // 既に最大サイズ以下の場合はそのまま返す
      return (originalWidth, originalHeight);
    }

    final widthRatio = _maxSize / originalWidth;
    final heightRatio = _maxSize / originalHeight;
    final ratio = widthRatio < heightRatio ? widthRatio : heightRatio;

    final targetWidth = (originalWidth * ratio).round();
    final targetHeight = (originalHeight * ratio).round();

    return (targetWidth.clamp(1, _maxSize), targetHeight.clamp(1, _maxSize));
  }
}
