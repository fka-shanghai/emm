import 'package:glados/glados.dart';
import 'package:test/test.dart';

import 'package:emm/domain/services/navigation_service.dart';

void main() {
  group('NavigationService - unit tests', () {
    group('nextIndex', () {
      test('通常ページ: 次のインデックスを返す', () {
        expect(NavigationService.nextIndex(0, 5), equals(1));
        expect(NavigationService.nextIndex(2, 5), equals(3));
        expect(NavigationService.nextIndex(3, 5), equals(4));
      });

      test('最後のページ: 先頭（0）に戻る（ループ）', () {
        expect(NavigationService.nextIndex(4, 5), equals(0));
        expect(NavigationService.nextIndex(0, 1), equals(0));
      });

      test('総ページ数1のとき: 常に0を返す', () {
        expect(NavigationService.nextIndex(0, 1), equals(0));
      });
    });

    group('prevIndex', () {
      test('通常ページ: 前のインデックスを返す', () {
        expect(NavigationService.prevIndex(1, 5), equals(0));
        expect(NavigationService.prevIndex(3, 5), equals(2));
        expect(NavigationService.prevIndex(4, 5), equals(3));
      });

      test('先頭ページ: 最後（total - 1）に移動する（ループ）', () {
        expect(NavigationService.prevIndex(0, 5), equals(4));
        expect(NavigationService.prevIndex(0, 1), equals(0));
      });

      test('総ページ数1のとき: 常に0を返す', () {
        expect(NavigationService.prevIndex(0, 1), equals(0));
      });
    });

    group('nextIndex と prevIndex の逆関係', () {
      test('prevIndex(nextIndex(i, n), n) == i', () {
        for (final n in [1, 2, 5, 10]) {
          for (var i = 0; i < n; i++) {
            expect(
              NavigationService.prevIndex(NavigationService.nextIndex(i, n), n),
              equals(i),
              reason: 'i=$i, n=$n',
            );
          }
        }
      });

      test('nextIndex(prevIndex(i, n), n) == i', () {
        for (final n in [1, 2, 5, 10]) {
          for (var i = 0; i < n; i++) {
            expect(
              NavigationService.nextIndex(NavigationService.prevIndex(i, n), n),
              equals(i),
              reason: 'i=$i, n=$n',
            );
          }
        }
      });
    });
  });

  // -------------------------------------------------------------------------
  // Property-based tests (glados)
  //
  // Strategy: generate n (positiveInt, total >= 1) and raw (positiveIntOrZero),
  // then derive i = raw % n so that 0 <= i < n always holds.
  // This avoids the need for `assume` and keeps generators simple.
  // -------------------------------------------------------------------------

  // Feature: cg-viewer, Property 4: 次ページインデックスのループ性
  // Validates: Requirements 2.2, 2.4
  group('Property 4: 次ページインデックスのループ性', () {
    Glados2<int, int>(
      any.positiveIntOrZero, // raw index seed
      any.positiveInt, // total (n >= 1)
      ExploreConfig(numRuns: 100),
    ).test(
      'nextIndex(i, n) == (i + 1) % n かつ結果は [0, n) の範囲内',
      (raw, n) {
        final i = raw % n; // 0 <= i < n
        final result = NavigationService.nextIndex(i, n);
        expect(result, equals((i + 1) % n));
        expect(result, greaterThanOrEqualTo(0));
        expect(result, lessThan(n));
      },
    );
  });

  // Feature: cg-viewer, Property 5: 前ページインデックスのループ性
  // Validates: Requirements 2.3, 2.5
  group('Property 5: 前ページインデックスのループ性', () {
    Glados2<int, int>(
      any.positiveIntOrZero, // raw index seed
      any.positiveInt, // total (n >= 1)
      ExploreConfig(numRuns: 100),
    ).test(
      'prevIndex(i, n) == (i - 1 + n) % n かつ結果は [0, n) の範囲内',
      (raw, n) {
        final i = raw % n; // 0 <= i < n
        final result = NavigationService.prevIndex(i, n);
        expect(result, equals((i - 1 + n) % n));
        expect(result, greaterThanOrEqualTo(0));
        expect(result, lessThan(n));
      },
    );
  });

  // Feature: cg-viewer, Property 6: ナビゲーションのラウンドトリップ
  // Validates: Requirements 2.2, 2.3, 2.4, 2.5
  group('Property 6: ナビゲーションのラウンドトリップ', () {
    Glados2<int, int>(
      any.positiveIntOrZero, // raw index seed
      any.positiveInt, // total (n >= 1)
      ExploreConfig(numRuns: 100),
    ).test(
      'prevIndex(nextIndex(i, n), n) == i',
      (raw, n) {
        final i = raw % n; // 0 <= i < n
        expect(
          NavigationService.prevIndex(NavigationService.nextIndex(i, n), n),
          equals(i),
        );
      },
    );

    Glados2<int, int>(
      any.positiveIntOrZero, // raw index seed
      any.positiveInt, // total (n >= 1)
      ExploreConfig(numRuns: 100),
    ).test(
      'nextIndex(prevIndex(i, n), n) == i',
      (raw, n) {
        final i = raw % n; // 0 <= i < n
        expect(
          NavigationService.nextIndex(NavigationService.prevIndex(i, n), n),
          equals(i),
        );
      },
    );
  });
}
