import 'dart:math';
import 'package:flutter/painting.dart';
import '../models/display_size_state.dart';

/// 表示サイズモード計算の純粋関数サービス
///
/// すべてのメソッドはステートレスな純粋関数として実装されており、
/// 副作用を持たない。
class DisplaySizeService {
  DisplaySizeService._();

  /// [state] の [DisplaySizeMode] を [mode] に変更した新しい [DisplaySizeState] を返す。
  ///
  /// [mode] が [DisplaySizeMode.custom] 以外の場合、[customInput] は null にリセットされる。
  /// [mode] が [DisplaySizeMode.custom] の場合も [customInput] は null にリセットされる
  /// （customInput を設定するには [setCustomMode] を使用すること）。
  static DisplaySizeState setMode(DisplaySizeState state, DisplaySizeMode mode) {
    return DisplaySizeState(
      mode: mode,
      customInput: null,
    );
  }

  /// [state] の [DisplaySizeMode] を [DisplaySizeMode.custom] に設定し、
  /// [customInput] を指定の入力値にした新しい [DisplaySizeState] を返す。
  static DisplaySizeState setCustomMode(
    DisplaySizeState state,
    CustomSizeInput input,
  ) {
    return DisplaySizeState(
      mode: DisplaySizeMode.custom,
      customInput: input,
    );
  }

  /// [state] のモードに応じて、画像を表示するためのスケール値（double）を算出する。
  ///
  /// - [DisplaySizeMode.fit]: 画像全体が表示領域に収まる最大スケール
  ///   `min(viewportWidth / imageWidth, viewportHeight / imageHeight)`
  /// - [DisplaySizeMode.actualSize]: `1.0`（原寸）
  /// - [DisplaySizeMode.dimensionFit]: 縦か横の一方に合わせるスケール
  ///   `max(viewportWidth / imageWidth, viewportHeight / imageHeight)`
  /// - [DisplaySizeMode.custom] + [CustomSizeByHeight]: `heightPx / imageHeight`
  /// - [DisplaySizeMode.custom] + [CustomSizeByWidth]: `widthPx / imageWidth`
  /// - [DisplaySizeMode.custom] + [CustomSizeByScale]: `scalePercent / 100.0`
  /// - [DisplaySizeMode.custom] で [customInput] が null の場合: `1.0`（フォールバック）
  ///
  /// [imageSize] または [viewportSize] のいずれかの幅・高さが 0 以下の場合は `1.0` を返す。
  static double computeScale(
    DisplaySizeState state,
    Size imageSize,
    Size viewportSize,
  ) {
    final imageWidth = imageSize.width;
    final imageHeight = imageSize.height;
    final viewportWidth = viewportSize.width;
    final viewportHeight = viewportSize.height;

    // ゼロ除算ガード
    if (imageWidth <= 0 || imageHeight <= 0 || viewportWidth <= 0 || viewportHeight <= 0) {
      return 1.0;
    }

    switch (state.mode) {
      case DisplaySizeMode.fit:
        return min(viewportWidth / imageWidth, viewportHeight / imageHeight);

      case DisplaySizeMode.actualSize:
        return 1.0;

      case DisplaySizeMode.dimensionFit:
        return max(viewportWidth / imageWidth, viewportHeight / imageHeight);

      case DisplaySizeMode.custom:
        final input = state.customInput;
        if (input == null) return 1.0;
        return switch (input) {
          CustomSizeByHeight(:final heightPx) => heightPx / imageHeight,
          CustomSizeByWidth(:final widthPx) => widthPx / imageWidth,
          CustomSizeByScale(:final scalePercent) => scalePercent / 100.0,
        };
    }
  }
}
