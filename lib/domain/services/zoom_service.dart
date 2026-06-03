import '../models/zoom_state.dart';

/// ズーム計算の純粋関数サービス
///
/// すべてのメソッドはステートレスな純粋関数として実装されており、
/// 副作用を持たない。
class ZoomService {
  ZoomService._();

  /// スケール値を [ZoomState.minScale, ZoomState.maxScale] の範囲にクランプする。
  ///
  /// - [s] が [ZoomState.minScale] 未満の場合は [ZoomState.minScale] を返す
  /// - [s] が [ZoomState.maxScale] を超える場合は [ZoomState.maxScale] を返す
  /// - それ以外はそのまま [s] を返す
  static double clampScale(double s) {
    if (s < ZoomState.minScale) return ZoomState.minScale;
    if (s > ZoomState.maxScale) return ZoomState.maxScale;
    return s;
  }

  /// 現在のスケール [s] から1ステップ（[ZoomState.scaleStep]）ズームインする。
  ///
  /// 結果は [clampScale] によって範囲内に収められる。
  static double zoomIn(double s) => clampScale(s + ZoomState.scaleStep);

  /// 現在のスケール [s] から1ステップ（[ZoomState.scaleStep]）ズームアウトする。
  ///
  /// 結果は [clampScale] によって範囲内に収められる。
  static double zoomOut(double s) => clampScale(s - ZoomState.scaleStep);

  /// [ZoomState.isFitMode] を反転させた新しい [ZoomState] を返す。
  ///
  /// 2回適用すると元の状態に戻る（ラウンドトリップ保証）。
  /// scale と panOffset は変更しない。
  static ZoomState toggleFitMode(ZoomState state) {
    return state.copyWith(isFitMode: !state.isFitMode);
  }
}
