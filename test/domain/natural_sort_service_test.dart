import 'package:test/test.dart';

import 'package:emm/domain/services/natural_sort_service.dart';
import 'package:emm/domain/models/image_entry.dart';

void main() {
  // ---------------------------------------------------------------------------
  // naturalCompare / _compareNatural のユニットテスト
  // （compareRelativePaths を通じて間接的に検証）
  // ---------------------------------------------------------------------------
  group('NaturalSortService - 自然順比較', () {
    group('数字部分の数値比較', () {
      test('数字なし文字列は辞書順で比較される', () {
        expect(
          NaturalSortService.compareRelativePaths('abc', 'abd'),
          lessThan(0),
        );
        expect(
          NaturalSortService.compareRelativePaths('abd', 'abc'),
          greaterThan(0),
        );
        expect(
          NaturalSortService.compareRelativePaths('abc', 'abc'),
          equals(0),
        );
      });

      test('数字部分は数値として比較される（"2" < "10"）', () {
        expect(
          NaturalSortService.compareRelativePaths('img2.jpg', 'img10.jpg'),
          lessThan(0),
        );
        expect(
          NaturalSortService.compareRelativePaths('img10.jpg', 'img2.jpg'),
          greaterThan(0),
        );
      });

      test('先頭ゼロ付き数字は数値として等しく扱われる', () {
        // "02" と "2" は数値比較では同じ 2 なので等しい
        expect(
          NaturalSortService.compareRelativePaths('img02.jpg', 'img2.jpg'),
          equals(0),
        );
      });

      test('数字のみの文字列を数値比較する', () {
        expect(
          NaturalSortService.compareRelativePaths('9', '10'),
          lessThan(0),
        );
        expect(
          NaturalSortService.compareRelativePaths('100', '99'),
          greaterThan(0),
        );
      });

      test('混合文字列の自然順ソート', () {
        final paths = ['img10.jpg', 'img2.jpg', 'img1.jpg', 'img20.jpg'];
        final sorted = NaturalSortService.sortPaths(paths, foldersFirst: false);
        expect(sorted, equals(['img1.jpg', 'img2.jpg', 'img10.jpg', 'img20.jpg']));
      });
    });

    group('大文字小文字区別なし比較', () {
      test('大文字小文字を区別せずに比較する', () {
        expect(
          NaturalSortService.compareRelativePaths('ABC.jpg', 'abc.jpg'),
          equals(0),
        );
        expect(
          NaturalSortService.compareRelativePaths('ABC.jpg', 'abd.jpg'),
          lessThan(0),
        );
      });

      test('大文字小文字混在のソート', () {
        final paths = ['B.jpg', 'a.jpg', 'C.jpg'];
        final sorted = NaturalSortService.sortPaths(paths, foldersFirst: false);
        expect(sorted, equals(['a.jpg', 'B.jpg', 'C.jpg']));
      });
    });

    group('空文字列・エッジケース', () {
      test('空文字列同士は等しい', () {
        expect(
          NaturalSortService.compareRelativePaths('', ''),
          equals(0),
        );
      });

      test('空文字列は非空文字列より前', () {
        expect(
          NaturalSortService.compareRelativePaths('', 'a'),
          lessThan(0),
        );
      });
    });
  });

  // ---------------------------------------------------------------------------
  // sortPaths のユニットテスト
  // ---------------------------------------------------------------------------
  group('NaturalSortService.sortPaths', () {
    group('フォルダ優先なし（foldersFirst: false）', () {
      test('ファイル名を自然順でソートする', () {
        final paths = ['img10.jpg', 'img2.jpg', 'img1.jpg'];
        final sorted = NaturalSortService.sortPaths(paths, foldersFirst: false);
        expect(sorted, equals(['img1.jpg', 'img2.jpg', 'img10.jpg']));
      });

      test('元のリストを変更しない', () {
        final paths = ['b.jpg', 'a.jpg'];
        final original = List<String>.from(paths);
        NaturalSortService.sortPaths(paths, foldersFirst: false);
        expect(paths, equals(original));
      });
    });

    group('フォルダ優先あり（foldersFirst: true、デフォルト）', () {
      test('フォルダ内ファイルをルートファイルより前に配置する', () {
        final paths = ['image.jpg', 'folder/image.jpg'];
        final sorted = NaturalSortService.sortPaths(paths);
        expect(sorted.first, equals('folder/image.jpg'));
        expect(sorted.last, equals('image.jpg'));
      });

      test('複数フォルダを自然順でソートし、ファイルより前に配置する', () {
        final paths = [
          'root.jpg',
          'folder2/img1.jpg',
          'folder1/img1.jpg',
          'folder10/img1.jpg',
        ];
        final sorted = NaturalSortService.sortPaths(paths);
        expect(sorted[0], equals('folder1/img1.jpg'));
        expect(sorted[1], equals('folder2/img1.jpg'));
        expect(sorted[2], equals('folder10/img1.jpg'));
        expect(sorted[3], equals('root.jpg'));
      });

      test('同じフォルダ内のファイルは自然順でソートされる', () {
        final paths = [
          'folder/img10.jpg',
          'folder/img2.jpg',
          'folder/img1.jpg',
        ];
        final sorted = NaturalSortService.sortPaths(paths);
        expect(sorted[0], equals('folder/img1.jpg'));
        expect(sorted[1], equals('folder/img2.jpg'));
        expect(sorted[2], equals('folder/img10.jpg'));
      });

      test('バックスラッシュセパレーターも認識する', () {
        final paths = [r'root.jpg', r'folder\image.jpg'];
        final sorted = NaturalSortService.sortPaths(paths);
        expect(sorted.first, equals(r'folder\image.jpg'));
        expect(sorted.last, equals(r'root.jpg'));
      });

      test('元のリストを変更しない', () {
        final paths = ['b.jpg', 'a/c.jpg'];
        final original = List<String>.from(paths);
        NaturalSortService.sortPaths(paths);
        expect(paths, equals(original));
      });

      test('空リストを返す', () {
        expect(NaturalSortService.sortPaths([]), isEmpty);
      });

      test('1要素リストをそのまま返す', () {
        expect(NaturalSortService.sortPaths(['a.jpg']), equals(['a.jpg']));
      });
    });
  });

  // ---------------------------------------------------------------------------
  // sortEntries のユニットテスト
  // ---------------------------------------------------------------------------
  group('NaturalSortService.sortEntries', () {
    test('ImageEntry を relativePath で自然順ソートする', () {
      final entries = [
        ImageEntry(relativePath: 'img10.jpg', source: FileImageSource('img10.jpg')),
        ImageEntry(relativePath: 'img2.jpg', source: FileImageSource('img2.jpg')),
        ImageEntry(relativePath: 'img1.jpg', source: FileImageSource('img1.jpg')),
      ];
      final sorted = NaturalSortService.sortEntries(
        entries,
        (e) => e.relativePath,
        foldersFirst: false,
      );
      expect(sorted[0].relativePath, equals('img1.jpg'));
      expect(sorted[1].relativePath, equals('img2.jpg'));
      expect(sorted[2].relativePath, equals('img10.jpg'));
    });

    test('フォルダ優先でソートする', () {
      final entries = [
        ImageEntry(relativePath: 'root.jpg', source: FileImageSource('root.jpg')),
        ImageEntry(relativePath: 'folder/img.jpg', source: FileImageSource('folder/img.jpg')),
      ];
      final sorted = NaturalSortService.sortEntries(entries, (e) => e.relativePath);
      expect(sorted[0].relativePath, equals('folder/img.jpg'));
      expect(sorted[1].relativePath, equals('root.jpg'));
    });

    test('元のリストを変更しない', () {
      final entries = [
        ImageEntry(relativePath: 'b.jpg', source: FileImageSource('b.jpg')),
        ImageEntry(relativePath: 'a.jpg', source: FileImageSource('a.jpg')),
      ];
      final original = List<ImageEntry>.from(entries);
      NaturalSortService.sortEntries(entries, (e) => e.relativePath);
      expect(entries[0].relativePath, equals(original[0].relativePath));
      expect(entries[1].relativePath, equals(original[1].relativePath));
    });

    test('汎用型（String）でも動作する', () {
      final items = ['img10', 'img2', 'img1'];
      final sorted = NaturalSortService.sortEntries(
        items,
        (s) => s,
        foldersFirst: false,
      );
      expect(sorted, equals(['img1', 'img2', 'img10']));
    });
  });

  // ---------------------------------------------------------------------------
  // sort(List<ImageEntry>) のユニットテスト
  // ---------------------------------------------------------------------------
  group('NaturalSortService.sort', () {
    test('ImageEntry リストを自然順・フォルダ優先でソートする', () {
      final entries = [
        ImageEntry(relativePath: 'root.jpg', source: FileImageSource('root.jpg')),
        ImageEntry(relativePath: 'folder2/img1.jpg', source: FileImageSource('folder2/img1.jpg')),
        ImageEntry(relativePath: 'folder1/img10.jpg', source: FileImageSource('folder1/img10.jpg')),
        ImageEntry(relativePath: 'folder1/img2.jpg', source: FileImageSource('folder1/img2.jpg')),
      ];
      final sorted = NaturalSortService.sort(entries);
      expect(sorted[0].relativePath, equals('folder1/img2.jpg'));
      expect(sorted[1].relativePath, equals('folder1/img10.jpg'));
      expect(sorted[2].relativePath, equals('folder2/img1.jpg'));
      expect(sorted[3].relativePath, equals('root.jpg'));
    });

    test('元のリストを変更しない', () {
      final entries = [
        ImageEntry(relativePath: 'b.jpg', source: FileImageSource('b.jpg')),
        ImageEntry(relativePath: 'a.jpg', source: FileImageSource('a.jpg')),
      ];
      NaturalSortService.sort(entries);
      expect(entries[0].relativePath, equals('b.jpg'));
    });

    test('空リストを返す', () {
      expect(NaturalSortService.sort([]), isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // compareRelativePaths のユニットテスト（フォルダ優先ロジック）
  // ---------------------------------------------------------------------------
  group('NaturalSortService.compareRelativePaths - フォルダ優先', () {
    test('フォルダ内ファイルはルートファイルより前', () {
      expect(
        NaturalSortService.compareRelativePaths('folder/img.jpg', 'img.jpg'),
        lessThan(0),
      );
      expect(
        NaturalSortService.compareRelativePaths('img.jpg', 'folder/img.jpg'),
        greaterThan(0),
      );
    });

    test('同じフォルダ内のファイルはファイル名で自然順比較', () {
      expect(
        NaturalSortService.compareRelativePaths('folder/img2.jpg', 'folder/img10.jpg'),
        lessThan(0),
      );
    });

    test('異なるフォルダはフォルダ名で自然順比較', () {
      expect(
        NaturalSortService.compareRelativePaths('folder2/img.jpg', 'folder10/img.jpg'),
        lessThan(0),
      );
    });

    test('ネストされたパスの比較', () {
      // folder1/sub1/img.jpg は folder1/img.jpg より後（サブフォルダ内はフォルダ優先）
      expect(
        NaturalSortService.compareRelativePaths('folder1/sub1/img.jpg', 'folder1/img.jpg'),
        lessThan(0),
      );
    });

    test('同じパスは等しい', () {
      expect(
        NaturalSortService.compareRelativePaths('folder/img.jpg', 'folder/img.jpg'),
        equals(0),
      );
    });
  });
}
