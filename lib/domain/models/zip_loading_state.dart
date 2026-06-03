/// ZIPブックのプログレッシブローディング状態を表すイミュータブルなモデル。
///
/// [ZipLoadingNotifier] が状態遷移を管理し、UIへのプログレス表示に使用する。
import 'package:flutter/foundation.dart';

import 'image_entry.dart';

/// ZIPブックのローディング状態
@immutable
class ZipLoadingState {
  /// 現在表示可能な画像エントリリスト（処理順、未ソート）
  final List<ImageEntry> images;

  /// アーカイブ処理が進行中かどうか
  final bool isLoading;

  /// ZIPセントラルディレクトリから取得した総エントリ数（null = 未取得）
  final int? totalEntryCount;

  /// 処理済み画像エントリ数
  final int processedImageCount;

  /// スキップされたエントリ数（I/Oエラー）
  final int skippedEntryCount;

  /// エラーメッセージ（null = エラーなし）
  final String? errorMessage;

  const ZipLoadingState({
    this.images = const [],
    this.isLoading = false,
    this.totalEntryCount,
    this.processedImageCount = 0,
    this.skippedEntryCount = 0,
    this.errorMessage,
  });

  ZipLoadingState copyWith({
    List<ImageEntry>? images,
    bool? isLoading,
    int? totalEntryCount,
    int? processedImageCount,
    int? skippedEntryCount,
    String? errorMessage,
  }) {
    return ZipLoadingState(
      images: images ?? this.images,
      isLoading: isLoading ?? this.isLoading,
      totalEntryCount: totalEntryCount ?? this.totalEntryCount,
      processedImageCount: processedImageCount ?? this.processedImageCount,
      skippedEntryCount: skippedEntryCount ?? this.skippedEntryCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZipLoadingState &&
          runtimeType == other.runtimeType &&
          listEquals(images, other.images) &&
          isLoading == other.isLoading &&
          totalEntryCount == other.totalEntryCount &&
          processedImageCount == other.processedImageCount &&
          skippedEntryCount == other.skippedEntryCount &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode =>
      Object.hash(
        Object.hashAll(images),
        isLoading,
        totalEntryCount,
        processedImageCount,
        skippedEntryCount,
        errorMessage,
      );
}
