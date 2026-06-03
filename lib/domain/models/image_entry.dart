import 'package:flutter/foundation.dart';

/// 画像ソースの抽象（sealed class）
sealed class ImageSource {}

/// ファイルシステム上の画像ソース
class FileImageSource extends ImageSource {
  final String absolutePath;

  FileImageSource(this.absolutePath);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileImageSource &&
          runtimeType == other.runtimeType &&
          absolutePath == other.absolutePath;

  @override
  int get hashCode => absolutePath.hashCode;
}

/// ZIPファイル内の画像ソース（バイト列）
class ZipImageSource extends ImageSource {
  final Uint8List bytes;

  ZipImageSource(this.bytes);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZipImageSource &&
          runtimeType == other.runtimeType &&
          listEquals(bytes, other.bytes);

  @override
  int get hashCode => Object.hashAll(bytes);
}

/// ブック内の1画像を表す
@immutable
class ImageEntry {
  final String relativePath;
  final ImageSource source;

  const ImageEntry({
    required this.relativePath,
    required this.source,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageEntry &&
          runtimeType == other.runtimeType &&
          relativePath == other.relativePath &&
          source == other.source;

  @override
  int get hashCode => relativePath.hashCode ^ source.hashCode;
}
