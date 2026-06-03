/// 画像ビューアのズーム状態（スケール・パンオフセット・フィットモード）を保持するイミュータブルなモデル。
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// ズーム状態
@immutable
class ZoomState {
  final double scale;
  final Offset panOffset;
  final bool isFitMode;

  static const double minScale = 0.25;
  static const double maxScale = 4.0;
  static const double scaleStep = 0.1;

  const ZoomState({
    this.scale = 1.0,
    this.panOffset = Offset.zero,
    this.isFitMode = true,
  });

  ZoomState copyWith({
    double? scale,
    Offset? panOffset,
    bool? isFitMode,
  }) {
    return ZoomState(
      scale: scale ?? this.scale,
      panOffset: panOffset ?? this.panOffset,
      isFitMode: isFitMode ?? this.isFitMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZoomState &&
          runtimeType == other.runtimeType &&
          scale == other.scale &&
          panOffset == other.panOffset &&
          isFitMode == other.isFitMode;

  @override
  int get hashCode =>
      scale.hashCode ^ panOffset.hashCode ^ isFitMode.hashCode;
}
