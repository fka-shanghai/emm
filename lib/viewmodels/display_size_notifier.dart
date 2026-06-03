import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/display_size_state.dart';
import '../domain/services/display_size_service.dart';

/// 表示サイズモードの状態を管理する Notifier
///
/// DisplaySizeService の純粋関数を呼び出して表示サイズモード操作を行う。
/// Requirements: 11.1, 11.2, 11.3, 11.5, 11.6
class DisplaySizeNotifier extends Notifier<DisplaySizeState> {
  @override
  DisplaySizeState build() {
    // 初期状態: DisplaySizeMode.fit（フィットモード）
    return DisplaySizeState.initial;
  }

  /// 表示サイズモードを設定する
  ///
  /// DisplaySizeService.setMode を呼び出し、state を更新する。
  /// [DisplaySizeMode.custom] 以外の場合、customInput は null にリセットされる。
  /// Requirements: 11.1, 11.2, 11.3
  void setMode(DisplaySizeMode mode) {
    state = DisplaySizeService.setMode(state, mode);
  }

  /// 指定サイズモードを設定する
  ///
  /// DisplaySizeService.setCustomMode を呼び出し、state を更新する。
  /// mode は DisplaySizeMode.custom に設定され、customInput に input が格納される。
  /// Requirements: 11.5
  void setCustomMode(CustomSizeInput input) {
    state = DisplaySizeService.setCustomMode(state, input);
  }
}

/// 表示サイズモードを管理する StateNotifierProvider
///
/// DisplaySizeNotifier を提供し、DisplaySizeState を保持する。
/// ページ送り操作（currentPageIndexProvider の更新）ではこの Provider は変更されない。
final displaySizeProvider =
    NotifierProvider<DisplaySizeNotifier, DisplaySizeState>(
  DisplaySizeNotifier.new,
);
