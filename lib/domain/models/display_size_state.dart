import 'package:flutter/foundation.dart';

/// 表示サイズモードの種別
enum DisplaySizeMode {
  fit, // C キー: フィットモード（既定値）。画像全体が表示領域に収まるよう最大化
  actualSize, // X キー: 原寸モード（100%）
  dimensionFit, // V キー: 縦横フィットモード（縦か横の短い辺に合わせる）
  custom, // B キー: 指定サイズモード（縦px・横px・倍率%のいずれか）
}

/// 指定サイズモード時の入力値
sealed class CustomSizeInput {
  const CustomSizeInput();

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => runtimeType.hashCode;
}

/// 縦ピクセル数で指定
class CustomSizeByHeight extends CustomSizeInput {
  final double heightPx;

  const CustomSizeByHeight(this.heightPx);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomSizeByHeight &&
          runtimeType == other.runtimeType &&
          heightPx == other.heightPx;

  @override
  int get hashCode => heightPx.hashCode;
}

/// 横ピクセル数で指定
class CustomSizeByWidth extends CustomSizeInput {
  final double widthPx;

  const CustomSizeByWidth(this.widthPx);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomSizeByWidth &&
          runtimeType == other.runtimeType &&
          widthPx == other.widthPx;

  @override
  int get hashCode => widthPx.hashCode;
}

/// 倍率（%）で指定
class CustomSizeByScale extends CustomSizeInput {
  final double scalePercent; // 例: 150.0 → 150%

  const CustomSizeByScale(this.scalePercent);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomSizeByScale &&
          runtimeType == other.runtimeType &&
          scalePercent == other.scalePercent;

  @override
  int get hashCode => scalePercent.hashCode;
}

/// 表示サイズモードの状態
@immutable
class DisplaySizeState {
  final DisplaySizeMode mode;
  final CustomSizeInput? customInput; // mode == custom のときのみ非null

  const DisplaySizeState({
    this.mode = DisplaySizeMode.fit,
    this.customInput,
  });

  /// 起動時の既定状態
  static const DisplaySizeState initial =
      DisplaySizeState(mode: DisplaySizeMode.fit);

  DisplaySizeState copyWith({
    DisplaySizeMode? mode,
    CustomSizeInput? customInput,
    bool clearCustomInput = false,
  }) {
    return DisplaySizeState(
      mode: mode ?? this.mode,
      customInput:
          clearCustomInput ? null : (customInput ?? this.customInput),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DisplaySizeState &&
          runtimeType == other.runtimeType &&
          mode == other.mode &&
          customInput == other.customInput;

  @override
  int get hashCode => mode.hashCode ^ customInput.hashCode;
}
