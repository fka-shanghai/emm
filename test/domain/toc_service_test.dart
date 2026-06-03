import 'package:glados/glados.dart';
import 'package:test/test.dart';
import 'package:emm/domain/models/toc_entry.dart';
import 'package:emm/domain/services/toc_service.dart';

void main() {
  group('TocService', () {
    // ---- ユニットテスト ----

    group('insertTocEntry', () {
      test('空リストへの挿入', () {
        final entry = TocEntry(id: 'a', pageIndex: 5, title: 'Page 5');
        final result = TocService.insertTocEntry([], entry);
        expect(result, [entry]);
      });

      test('先頭より小さい pageIndex を挿入', () {
        final existing = TocEntry(id: 'b', pageIndex: 10, title: 'Page 10');
        final entry = TocEntry(id: 'a', pageIndex: 3, title: 'Page 3');
        final result = TocService.insertTocEntry([existing], entry);
        expect(result.map((e) => e.pageIndex).toList(), [3, 10]);
      });

      test('末尾より大きい pageIndex を挿入', () {
        final existing = TocEntry(id: 'a', pageIndex: 3, title: 'Page 3');
        final entry = TocEntry(id: 'b', pageIndex: 10, title: 'Page 10');
        final result = TocService.insertTocEntry([existing], entry);
        expect(result.map((e) => e.pageIndex).toList(), [3, 10]);
      });

      test('中間への挿入で昇順を維持', () {
        final list = [
          TocEntry(id: 'a', pageIndex: 1, title: 'p1'),
          TocEntry(id: 'b', pageIndex: 5, title: 'p5'),
          TocEntry(id: 'c', pageIndex: 9, title: 'p9'),
        ];
        final entry = TocEntry(id: 'd', pageIndex: 4, title: 'p4');
        final result = TocService.insertTocEntry(list, entry);
        expect(result.map((e) => e.pageIndex).toList(), [1, 4, 5, 9]);
      });

      test('同じ pageIndex を持つエントリの後ろに挿入', () {
        final existing = TocEntry(id: 'a', pageIndex: 5, title: 'first');
        final entry = TocEntry(id: 'b', pageIndex: 5, title: 'second');
        final result = TocService.insertTocEntry([existing], entry);
        expect(result.length, 2);
        expect(result[0].id, 'a');
        expect(result[1].id, 'b');
      });

      test('元のリストを変更しない（純粋関数）', () {
        final original = [
          TocEntry(id: 'a', pageIndex: 3, title: 'p3'),
        ];
        final entry = TocEntry(id: 'b', pageIndex: 1, title: 'p1');
        TocService.insertTocEntry(original, entry);
        expect(original.length, 1);
        expect(original[0].id, 'a');
      });
    });

    group('removeTocEntry', () {
      test('存在するエントリを削除', () {
        final list = [
          TocEntry(id: 'a', pageIndex: 1, title: 'p1'),
          TocEntry(id: 'b', pageIndex: 5, title: 'p5'),
          TocEntry(id: 'c', pageIndex: 9, title: 'p9'),
        ];
        final result = TocService.removeTocEntry(list, 'b');
        expect(result.map((e) => e.id).toList(), ['a', 'c']);
      });

      test('存在しない ID を削除しても変化なし', () {
        final list = [
          TocEntry(id: 'a', pageIndex: 1, title: 'p1'),
        ];
        final result = TocService.removeTocEntry(list, 'nonexistent');
        expect(result.length, 1);
        expect(result[0].id, 'a');
      });

      test('空リストからの削除', () {
        final result = TocService.removeTocEntry([], 'any');
        expect(result, isEmpty);
      });

      test('元のリストを変更しない（純粋関数）', () {
        final original = [
          TocEntry(id: 'a', pageIndex: 1, title: 'p1'),
          TocEntry(id: 'b', pageIndex: 5, title: 'p5'),
        ];
        TocService.removeTocEntry(original, 'a');
        expect(original.length, 2);
      });
    });

    // ---- プロパティベーステスト ----

    // Feature: cg-viewer, Property 14: 目次エントリ挿入後の昇順維持
    // Validates: Requirements 9.3
    group('Property 14: 目次エントリ挿入後の昇順維持', () {
      Glados2<List<int>, int>().test(
        'insertTocEntry の結果は pageIndex 昇順を維持する',
        (pageIndices, newPageIndex) {
          // 昇順ソート済みリストを生成
          final sortedIndices = List<int>.from(pageIndices)..sort();
          final list = sortedIndices
              .asMap()
              .entries
              .map((e) => TocEntry(
                    id: 'entry_${e.key}',
                    pageIndex: e.value,
                    title: 'title_${e.key}',
                  ))
              .toList();

          final newEntry = TocEntry(
            id: 'new_entry',
            pageIndex: newPageIndex,
            title: 'new title',
          );

          final result = TocService.insertTocEntry(list, newEntry);

          // 結果が昇順であることを確認
          for (int i = 0; i < result.length - 1; i++) {
            expect(
              result[i].pageIndex,
              lessThanOrEqualTo(result[i + 1].pageIndex),
              reason:
                  'result[$i].pageIndex (${result[i].pageIndex}) should be <= result[${i + 1}].pageIndex (${result[i + 1].pageIndex})',
            );
          }
        },
      );

      Glados2<List<int>, int>().test(
        'insertTocEntry の結果は元のリストより要素が1つ多い',
        (pageIndices, newPageIndex) {
          final sortedIndices = List<int>.from(pageIndices)..sort();
          final list = sortedIndices
              .asMap()
              .entries
              .map((e) => TocEntry(
                    id: 'entry_${e.key}',
                    pageIndex: e.value,
                    title: 'title_${e.key}',
                  ))
              .toList();

          final newEntry = TocEntry(
            id: 'new_entry',
            pageIndex: newPageIndex,
            title: 'new title',
          );

          final result = TocService.insertTocEntry(list, newEntry);
          expect(result.length, list.length + 1);
        },
      );

      Glados2<List<int>, int>().test(
        'insertTocEntry の結果に新規エントリが含まれる',
        (pageIndices, newPageIndex) {
          final sortedIndices = List<int>.from(pageIndices)..sort();
          final list = sortedIndices
              .asMap()
              .entries
              .map((e) => TocEntry(
                    id: 'entry_${e.key}',
                    pageIndex: e.value,
                    title: 'title_${e.key}',
                  ))
              .toList();

          final newEntry = TocEntry(
            id: 'new_entry',
            pageIndex: newPageIndex,
            title: 'new title',
          );

          final result = TocService.insertTocEntry(list, newEntry);
          expect(result.any((e) => e.id == 'new_entry'), isTrue);
        },
      );
    });

    // Feature: cg-viewer, Property 15: 目次エントリ削除後の不在保証
    // Validates: Requirements 9.8
    group('Property 15: 目次エントリ削除後の不在保証', () {
      Glados<List<int>>().test(
        'removeTocEntry 後に削除したエントリが存在しない',
        (pageIndices) {
          if (pageIndices.isEmpty) return;

          final list = pageIndices
              .asMap()
              .entries
              .map((e) => TocEntry(
                    id: 'entry_${e.key}',
                    pageIndex: e.value,
                    title: 'title_${e.key}',
                  ))
              .toList();

          // リスト内の任意のエントリを削除
          final targetEntry = list.first;
          final result = TocService.removeTocEntry(list, targetEntry.id);

          expect(result.any((e) => e.id == targetEntry.id), isFalse);
        },
      );

      Glados<List<int>>().test(
        'removeTocEntry 後のリストは元より要素が1つ少ない（対象が存在する場合）',
        (pageIndices) {
          if (pageIndices.isEmpty) return;

          final list = pageIndices
              .asMap()
              .entries
              .map((e) => TocEntry(
                    id: 'entry_${e.key}',
                    pageIndex: e.value,
                    title: 'title_${e.key}',
                  ))
              .toList();

          final targetEntry = list.first;
          final result = TocService.removeTocEntry(list, targetEntry.id);

          expect(result.length, list.length - 1);
        },
      );
    });
  });
}
