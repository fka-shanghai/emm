import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/zoom_state.dart';
import '../domain/services/zoom_service.dart';

/// ズーム状態を管理する Notifier
///
/// ZoomService の純粋関数を呼び出してズーム操作を行う。
/// Requirements: 6.1, 6.2, 6.3, 6.5
class ZoomNotifier extends Notifier<ZoomState> {
  @override
  ZoomState build() {
    // 初期状態: scale=1.0, panOffset=Offset.zero, isFitMode=true
    return const ZoomState();
  }

  /// ズームインする（1ステップ = 10%）
  ///
  /// ZoomService.zoomIn を呼び出し、フィットモードを解除する。
  /// Requirements: 6.1, 6.2
  void zoomIn() {
    final newScale = ZoomService.zoomIn(state.scale);
    state = state.copyWith(scale: newScale, isFitMode: false);
  }

  /// ズームアウトする（1ステップ = 10%）
  ///
  /// ZoomService.zoomOut を呼び出し、フィットモードを解除する。
  /// Requirements: 6.1, 6.2
  void zoomOut() {
    final newScale = ZoomService.zoomOut(state.scale);
    state = state.copyWith(scale: newScale, isFitMode: false);
  }

  /// フィット表示と実寸表示を切り替える
  ///
  /// ZoomService.toggleFitMode を呼び出す。
  /// Requirements: 6.3
  void toggleFitMode() {
    state = ZoomService.toggleFitMode(state);
  }

  /// パンオフセットを更新する
  ///
  /// 現在の panOffset に delta を加算する。
  /// Requirements: 6.5
  void updatePanOffset(Offset delta) {
    state = state.copyWith(panOffset: state.panOffset + delta);
  }

  /// ズーム状態を初期状態にリセットする
  ///
  /// scale=1.0, panOffset=Offset.zero, isFitMode=true に戻す。
  void resetZoom() {
    state = const ZoomState();
  }
}

/// ズーム状態を管理する NotifierProvider
///
/// ZoomNotifier を提供し、ZoomState を保持する。
final zoomStateProvider = NotifierProvider<ZoomNotifier, ZoomState>(
  ZoomNotifier.new,
);
