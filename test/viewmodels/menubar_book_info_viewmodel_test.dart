// タスク 2.1: MenuBarBookInfoViewModel のユニットテスト（境界値・エッジケース）
//
// MenuBarBookInfoViewModel の以下のメソッドを検証する:
// - buildPageIndicatorText: ページインジケーター文字列の生成
// - buildImageFileName: 画像ファイル名の抽出
// - buildBookFileName: ブックファイル名の省略処理
//
// Validates: Requirements 1.1, 1.2, 1.3, 2.1, 2.2, 3.1, 3.2, 3.3, 4.1, 4.2

import 'package:test/test.dart';

import 'package:emm/viewmodels/menubar_book_info_viewmodel.dart';

void main() {
  const vm = MenuBarBookInfoViewModel();

  // -------------------------------------------------------------------------
  // buildPageIndicatorText
  // -------------------------------------------------------------------------

  group('buildPageIndicatorText', () {
    test('currentIndex=0, totalImages=10, isLoading=false → "1 / 10"', () {
      expect(
        vm.buildPageIndicatorText(
          currentIndex: 0,
          totalImages: 10,
          isLoading: false,
        ),
        equals('1 / 10'),
      );
    });

    test('currentIndex=0, totalImages=10, isLoading=true → "1 / 10+（処理中）"', () {
      expect(
        vm.buildPageIndicatorText(
          currentIndex: 0,
          totalImages: 10,
          isLoading: true,
        ),
        equals('1 / 10+（処理中）'),
      );
    });

    test('currentIndex=9, totalImages=10, isLoading=false → "10 / 10"', () {
      expect(
        vm.buildPageIndicatorText(
          currentIndex: 9,
          totalImages: 10,
          isLoading: false,
        ),
        equals('10 / 10'),
      );
    });
  });

  // -------------------------------------------------------------------------
  // buildImageFileName
  // -------------------------------------------------------------------------

  group('buildImageFileName', () {
    test('"folder/sub/image.jpg" → "image.jpg"', () {
      expect(vm.buildImageFileName('folder/sub/image.jpg'), equals('image.jpg'));
    });

    test(r'"folder\image.jpg" → "image.jpg"', () {
      expect(vm.buildImageFileName(r'folder\image.jpg'), equals('image.jpg'));
    });

    test('"image.jpg"（パス区切りなし）→ "image.jpg"', () {
      expect(vm.buildImageFileName('image.jpg'), equals('image.jpg'));
    });

    test('空文字列 → ""', () {
      expect(vm.buildImageFileName(''), equals(''));
    });
  });

  // -------------------------------------------------------------------------
  // buildBookFileName
  // -------------------------------------------------------------------------

  group('buildBookFileName', () {
    test('"a" * 255 → 省略なしでそのまま返す', () {
      final input = 'a' * 255;
      expect(vm.buildBookFileName(input), equals(input));
    });

    test('"a" * 256 → 先頭255文字 + "…"', () {
      final input = 'a' * 256;
      final expected = 'a' * 255 + '…';
      expect(vm.buildBookFileName(input), equals(expected));
    });
  });
}
