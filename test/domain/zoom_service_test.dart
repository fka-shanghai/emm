import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emm/domain/models/zoom_state.dart';
import 'package:emm/domain/services/zoom_service.dart';

void main() {
  group('ZoomService.clampScale', () {
    test('値が範囲内のときそのまま返す', () {
      expect(ZoomService.clampScale(1.0), equals(1.0));
      expect(ZoomService.clampScale(0.25), equals(0.25));
      expect(ZoomService.clampScale(4.0), equals(4.0));
      expect(ZoomService.clampScale(2.5), equals(2.5));
    });

    test('最小値未満のときminScaleを返す', () {
      expect(ZoomService.clampScale(0.0), equals(ZoomState.minScale));
      expect(ZoomService.clampScale(-1.0), equals(ZoomState.minScale));
      expect(ZoomService.clampScale(0.24), equals(ZoomState.minScale));
    });

    test('最大値超過のときmaxScaleを返す', () {
      expect(ZoomService.clampScale(5.0), equals(ZoomState.maxScale));
      expect(ZoomService.clampScale(100.0), equals(ZoomState.maxScale));
      expect(ZoomService.clampScale(4.01), equals(ZoomState.maxScale));
    });

    test('境界値を正確に返す', () {
      expect(ZoomService.clampScale(ZoomState.minScale), equals(ZoomState.minScale));
      expect(ZoomService.clampScale(ZoomState.maxScale), equals(ZoomState.maxScale));
    });
  });

  group('ZoomService.zoomIn', () {
    test('スケールを0.1増加させる', () {
      expect(ZoomService.zoomIn(1.0), closeTo(1.1, 1e-10));
      expect(ZoomService.zoomIn(0.5), closeTo(0.6, 1e-10));
      expect(ZoomService.zoomIn(2.0), closeTo(2.1, 1e-10));
    });

    test('最大値を超えないようにクランプする', () {
      expect(ZoomService.zoomIn(4.0), equals(ZoomState.maxScale));
      expect(ZoomService.zoomIn(3.95), equals(ZoomState.maxScale));
    });

    test('最小値付近でも正しく動作する', () {
      expect(ZoomService.zoomIn(ZoomState.minScale), closeTo(0.35, 1e-10));
    });
  });

  group('ZoomService.zoomOut', () {
    test('スケールを0.1減少させる', () {
      expect(ZoomService.zoomOut(1.0), closeTo(0.9, 1e-10));
      expect(ZoomService.zoomOut(2.0), closeTo(1.9, 1e-10));
      expect(ZoomService.zoomOut(0.5), closeTo(0.4, 1e-10));
    });

    test('最小値を下回らないようにクランプする', () {
      expect(ZoomService.zoomOut(0.25), equals(ZoomState.minScale));
      // 0.3 - 0.1 = 0.2 < minScale(0.25) なのでクランプされる
      expect(ZoomService.zoomOut(0.3), equals(ZoomState.minScale));
    });

    test('最大値付近でも正しく動作する', () {
      expect(ZoomService.zoomOut(ZoomState.maxScale), closeTo(3.9, 1e-10));
    });
  });

  group('ZoomService.toggleFitMode', () {
    test('isFitModeをtrueからfalseに切り替える', () {
      const state = ZoomState(isFitMode: true);
      final result = ZoomService.toggleFitMode(state);
      expect(result.isFitMode, isFalse);
    });

    test('isFitModeをfalseからtrueに切り替える', () {
      const state = ZoomState(isFitMode: false);
      final result = ZoomService.toggleFitMode(state);
      expect(result.isFitMode, isTrue);
    });

    test('scaleとpanOffsetは変更しない', () {
      const state = ZoomState(scale: 2.5, panOffset: Offset(10, 20), isFitMode: true);
      final result = ZoomService.toggleFitMode(state);
      expect(result.scale, equals(2.5));
      expect(result.panOffset, equals(const Offset(10, 20)));
    });

    test('2回適用すると元の状態に戻る（ラウンドトリップ）', () {
      const state = ZoomState(scale: 1.5, panOffset: Offset(5, 10), isFitMode: true);
      final toggled = ZoomService.toggleFitMode(state);
      final roundTripped = ZoomService.toggleFitMode(toggled);
      expect(roundTripped, equals(state));
    });

    test('isFitMode=falseでも2回適用で元に戻る', () {
      const state = ZoomState(scale: 0.5, panOffset: Offset.zero, isFitMode: false);
      final toggled = ZoomService.toggleFitMode(state);
      final roundTripped = ZoomService.toggleFitMode(toggled);
      expect(roundTripped, equals(state));
    });
  });
}
