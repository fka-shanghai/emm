import 'package:glados/glados.dart';
import 'package:test/test.dart';
import 'package:emm/domain/models/book.dart';
import 'package:emm/domain/models/book_list.dart';
import 'package:emm/domain/services/book_list_service.dart';

// テスト用ヘルパー
Book makeBook(String id) => Book(
      id: id,
      path: '/path/$id',
      type: BookType.folder,
      displayName: 'Book $id',
      addedAt: DateTime(2024, 1, 1),
    );

BookList makeBookList(String id, List<Book> books) =>
    BookList(id: id, name: 'List $id', books: books);

void main() {
  group('BookListService', () {
    // ---- ユニットテスト: removeBook ----

    group('removeBook', () {
      test('存在するブックIDを削除すると、そのブックが除去される', () {
        final books = [makeBook('a'), makeBook('b'), makeBook('c')];
        final result = BookListService.removeBook(books, 'b');
        expect(result.map((b) => b.id).toList(), ['a', 'c']);
      });

      test('存在しないIDを削除しても変化なし', () {
        final books = [makeBook('a'), makeBook('b')];
        final result = BookListService.removeBook(books, 'nonexistent');
        expect(result.map((b) => b.id).toList(), ['a', 'b']);
      });

      test('空リストからの削除', () {
        final result = BookListService.removeBook([], 'any');
        expect(result, isEmpty);
      });

      test('元のリストを変更しない（純粋関数）', () {
        final original = [makeBook('a'), makeBook('b')];
        BookListService.removeBook(original, 'a');
        expect(original.length, 2);
        expect(original[0].id, 'a');
      });
    });

    // ---- ユニットテスト: canDeleteBookList ----

    group('canDeleteBookList', () {
      test('2件以上のブックリストがある場合は true', () {
        final lists = [
          makeBookList('1', []),
          makeBookList('2', []),
        ];
        expect(BookListService.canDeleteBookList(lists), isTrue);
      });

      test('3件のブックリストがある場合は true', () {
        final lists = [
          makeBookList('1', []),
          makeBookList('2', []),
          makeBookList('3', []),
        ];
        expect(BookListService.canDeleteBookList(lists), isTrue);
      });

      test('1件のブックリストがある場合は false', () {
        final lists = [makeBookList('1', [])];
        expect(BookListService.canDeleteBookList(lists), isFalse);
      });

      test('空リストの場合は false', () {
        expect(BookListService.canDeleteBookList([]), isFalse);
      });
    });

    // ---- プロパティベーステスト ----

    // Feature: cg-viewer, Property 13: ブック削除後の不在保証
    // Validates: Requirements 4.4
    group('Property 13: ブック削除後の不在保証', () {
      Glados<List<int>>().test(
        'removeBook 後に削除したブックが存在しない',
        (indices) {
          if (indices.isEmpty) return;

          final books = indices
              .asMap()
              .entries
              .map((e) => makeBook('book_${e.key}'))
              .toList();

          // リスト内の先頭ブックを削除対象とする
          final targetId = books.first.id;
          final result = BookListService.removeBook(books, targetId);

          expect(result.any((b) => b.id == targetId), isFalse);
        },
      );

      Glados<List<int>>().test(
        'removeBook 後のリストは元より要素が1つ少ない（対象が存在する場合）',
        (indices) {
          if (indices.isEmpty) return;

          final books = indices
              .asMap()
              .entries
              .map((e) => makeBook('book_${e.key}'))
              .toList();

          final targetId = books.first.id;
          final result = BookListService.removeBook(books, targetId);

          expect(result.length, books.length - 1);
        },
      );
    });

    // Feature: cg-viewer, Property 16: ブックリストの最小件数不変条件
    // Validates: Requirements 10.9
    group('Property 16: ブックリストの最小件数不変条件', () {
      Glados<List<int>>().test(
        'canDeleteBookList が true の場合のみ削除を行い、結果が常に1件以上である',
        (indices) {
          if (indices.length < 2) return;

          final bookLists = indices
              .asMap()
              .entries
              .map((e) => makeBookList('list_${e.key}', []))
              .toList();

          // canDeleteBookList が true の場合のみ削除
          if (BookListService.canDeleteBookList(bookLists)) {
            final remaining =
                bookLists.where((bl) => bl.id != bookLists.first.id).toList();
            expect(remaining.length, greaterThanOrEqualTo(1));
          }
        },
      );

      Glados<List<int>>().test(
        'canDeleteBookList は2件以上の場合のみ true を返す',
        (indices) {
          final bookLists = indices
              .asMap()
              .entries
              .map((e) => makeBookList('list_${e.key}', []))
              .toList();

          final canDelete = BookListService.canDeleteBookList(bookLists);
          if (canDelete) {
            expect(bookLists.length, greaterThanOrEqualTo(2));
          } else {
            expect(bookLists.length, lessThanOrEqualTo(1));
          }
        },
      );
    });
  });
}
