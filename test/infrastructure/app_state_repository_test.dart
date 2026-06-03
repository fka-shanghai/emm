// Feature: cg-viewer, Property 12: AppState シリアライズのラウンドトリップ
//
// Validates: Requirements 4.7, 8.6, 10.10
//
// Property 12: AppState シリアライズのラウンドトリップ
// For any valid AppState object, serializing to JSON and deserializing back
// should produce an equal AppState.

import 'dart:convert';

import 'package:glados/glados.dart';
import 'package:test/test.dart';

import 'package:emm/domain/models/app_state.dart';
import 'package:emm/domain/models/book.dart';
import 'package:emm/domain/models/book_list.dart';
import 'package:emm/domain/models/toc_entry.dart';

// ---------------------------------------------------------------------------
// Custom Glados generators
// ---------------------------------------------------------------------------

extension TocEntryAny on Any {
  Generator<TocEntry> get tocEntry => combine3(
        nonEmptyLetterOrDigits,
        positiveIntOrZero,
        nonEmptyLetterOrDigits,
        (String id, int pageIndex, String title) => TocEntry(
          id: id,
          pageIndex: pageIndex,
          title: title,
        ),
      );
}

extension BookTypeAny on Any {
  Generator<BookType> get bookType => choose([BookType.folder, BookType.zip]);
}

extension BookAny on Any {
  Generator<Book> get book => combine5(
        nonEmptyLetterOrDigits,
        nonEmptyLetterOrDigits,
        bookType,
        nonEmptyLetterOrDigits,
        dateTime,
        (
          String id,
          String path,
          BookType type,
          String displayName,
          DateTime addedAt,
        ) =>
            Book(
          id: id,
          path: path,
          type: type,
          displayName: displayName,
          addedAt: addedAt,
        ),
      );
}

extension BookListAny on Any {
  Generator<BookList> get bookList => combine3(
        nonEmptyLetterOrDigits,
        nonEmptyLetterOrDigits,
        list(book),
        (String id, String name, List<Book> books) => BookList(
          id: id,
          name: name,
          books: books,
        ),
      );
}

extension PaneWidthsAny on Any {
  Generator<PaneWidths> get paneWidths => combine2(
        doubleInRange(50.0, 2000.0),
        doubleInRange(50.0, 2000.0),
        (double left, double right) => PaneWidths(
          leftPaneWidth: left,
          rightPaneWidth: right,
        ),
      );
}

extension AppStateAny on Any {
  Generator<AppState> get appState => combine4(
        nonEmptyList(bookList),
        nonEmptyLetterOrDigits,
        map(nonEmptyLetterOrDigits, list(tocEntry)),
        paneWidths,
        (
          List<BookList> bookLists,
          String activeBookListId,
          Map<String, List<TocEntry>> tocMap,
          PaneWidths pw,
        ) =>
            AppState(
          bookLists: bookLists,
          activeBookListId: activeBookListId,
          tocMap: tocMap,
          paneWidths: pw,
        ),
      );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('AppState serialization', () {
    // Property 12: AppState シリアライズのラウンドトリップ
    // Validates: Requirements 4.7, 8.6, 10.10
    Glados(
      any.appState,
      ExploreConfig(numRuns: 100),
    ).test(
      'round-trip: AppState.fromJson(state.toJson()) == state',
      (AppState state) {
        final json = state.toJson();
        final restored = AppState.fromJson(json);
        expect(restored, equals(state));
      },
    );

    // Additional round-trip via JSON string (as stored in shared_preferences)
    Glados(
      any.appState,
      ExploreConfig(numRuns: 100),
    ).test(
      'round-trip via JSON string encoding preserves AppState',
      (AppState state) {
        final jsonString = jsonEncode(state.toJson());
        final restored =
            AppState.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
        expect(restored, equals(state));
      },
    );

    // Example-based tests for specific edge cases
    test('empty bookLists list serializes and deserializes correctly', () {
      final state = AppState(
        bookLists: [],
        activeBookListId: 'list-1',
        tocMap: {},
        paneWidths: const PaneWidths(),
      );
      final restored = AppState.fromJson(state.toJson());
      expect(restored, equals(state));
    });

    test('AppState with multiple BookLists and TocEntries round-trips', () {
      final state = AppState(
        bookLists: [
          BookList(
            id: 'bl-1',
            name: 'マンガ',
            books: [
              Book(
                id: 'b-1',
                path: 'C:\\Users\\user\\manga',
                type: BookType.folder,
                displayName: 'manga',
                addedAt: DateTime.utc(2024, 1, 1),
              ),
              Book(
                id: 'b-2',
                path: 'C:\\Users\\user\\cg.zip',
                type: BookType.zip,
                displayName: 'cg.zip',
                addedAt: DateTime.utc(2024, 6, 15, 12, 30),
              ),
            ],
          ),
          BookList(
            id: 'bl-2',
            name: 'CG集',
            books: [],
          ),
        ],
        activeBookListId: 'bl-1',
        tocMap: {
          'b-1': [
            const TocEntry(id: 'toc-1', pageIndex: 0, title: '001.jpg'),
            const TocEntry(id: 'toc-2', pageIndex: 5, title: 'chapter2'),
          ],
        },
        paneWidths: const PaneWidths(
          leftPaneWidth: 200.0,
          rightPaneWidth: 220.0,
        ),
      );

      final restored = AppState.fromJson(state.toJson());
      expect(restored, equals(state));
    });

    test('PaneWidths serializes and deserializes correctly', () {
      const pw = PaneWidths(leftPaneWidth: 150.5, rightPaneWidth: 300.0);
      final restored = PaneWidths.fromJson(pw.toJson());
      expect(restored, equals(pw));
    });

    test('Book with folder type round-trips', () {
      final book = Book(
        id: 'uuid-1',
        path: '/home/user/pictures',
        type: BookType.folder,
        displayName: 'pictures',
        addedAt: DateTime.utc(2024, 3, 15),
      );
      final restored = Book.fromJson(book.toJson());
      expect(restored, equals(book));
    });

    test('Book with zip type round-trips', () {
      final book = Book(
        id: 'uuid-2',
        path: '/home/user/archive.zip',
        type: BookType.zip,
        displayName: 'archive.zip',
        addedAt: DateTime.utc(2024, 3, 15, 10, 20, 30),
      );
      final restored = Book.fromJson(book.toJson());
      expect(restored, equals(book));
    });

    test('TocEntry round-trips', () {
      const entry = TocEntry(id: 'toc-uuid', pageIndex: 42, title: 'Chapter 1');
      final restored = TocEntry.fromJson(entry.toJson());
      expect(restored, equals(entry));
    });

    test('AppState JSON contains version field', () {
      final state = AppState(
        bookLists: [],
        activeBookListId: '',
        tocMap: {},
        paneWidths: const PaneWidths(),
      );
      final json = state.toJson();
      expect(json['version'], equals(1));
    });
  });
}
