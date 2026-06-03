// Feature: book-meta-search
// Property 2〜8: BookMetaSearchService の検索ロジック
import 'package:glados/glados.dart';
import 'package:test/test.dart';
import 'package:emm/domain/models/book.dart';
import 'package:emm/domain/models/book_list.dart';
import 'package:emm/domain/models/book_meta.dart';
import 'package:emm/domain/models/meta_search_query.dart';
import 'package:emm/domain/services/book_meta_search_service.dart';

// ---------------------------------------------------------------------------
// テスト用ジェネレータ拡張
// ---------------------------------------------------------------------------

extension AnyBookMetaExt on Any {
  Generator<BookMeta> get bookMeta => combine5(
        any.letters,
        any.letters,
        any.letters,
        any.letters,
        any.letters,
        (String a, String b, String c, String d, String e) => BookMeta(
          author: a,
          tags: b,
          issue: c,
          clazz: d,
          series: e,
        ),
      );

  Generator<MetaSearchQuery> get metaSearchQuery => combine5(
        any.letters,
        any.letters,
        any.letters,
        any.letters,
        any.letters,
        (String a, String b, String c, String d, String e) => MetaSearchQuery(
          author: a,
          tags: b,
          issue: c,
          clazz: d,
          series: e,
        ),
      );
}

// ---------------------------------------------------------------------------
// ヘルパー関数
// ---------------------------------------------------------------------------

Book makeBook(String id) => Book(
      id: id,
      path: '/path/$id',
      type: BookType.folder,
      displayName: 'Book $id',
      addedAt: DateTime(2024, 1, 1),
    );

/// metas リストから BookList と metaMap のペアを生成する
(BookList, Map<String, BookMeta>) makeBookListWithMeta(List<BookMeta> metas) {
  final books = List.generate(metas.length, (i) => makeBook('book_$i'));
  final metaMap = {
    for (var i = 0; i < books.length; i++) books[i].id: metas[i],
  };
  final bookList = BookList(id: 'list_0', name: 'Test List', books: books);
  return (bookList, metaMap);
}

// ---------------------------------------------------------------------------
void main() {
  // ---------------------------------------------------------------------------
  // Property 2: author・issue・series の部分一致マッチング
  // Validates: Requirements 6.2
  // ---------------------------------------------------------------------------
  group('Property 2: author・issue・series の部分一致マッチング', () {
    // --- author true ケース ---
    // 戦略: v = q + suffix にすれば v.lower.contains(q.lower) が成立する
    Glados2<String, String>(
      any.nonEmptyLetters,
      any.letters,
      ExploreConfig(numRuns: 100),
    ).test(
      'author: v に q が含まれるとき matches は true',
      (String q, String suffix) {
        final v = q + suffix;
        final meta = BookMeta(author: v);
        final query = MetaSearchQuery(author: q);
        expect(BookMetaSearchService.matches(meta, query), isTrue);
      },
    );

    // --- author false ケース ---
    // 戦略: v = '' かつ q が非空 → contains は false
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'author: v が空文字列で q が非空なら matches は false',
      (String q) {
        final meta = const BookMeta(author: '');
        final query = MetaSearchQuery(author: q);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );

    // --- issue true ケース ---
    Glados2<String, String>(
      any.nonEmptyLetters,
      any.letters,
      ExploreConfig(numRuns: 100),
    ).test(
      'issue: v に q が含まれるとき matches は true',
      (String q, String suffix) {
        final v = q + suffix;
        final meta = BookMeta(issue: v);
        final query = MetaSearchQuery(issue: q);
        expect(BookMetaSearchService.matches(meta, query), isTrue);
      },
    );

    // --- issue false ケース ---
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'issue: v が空文字列で q が非空なら matches は false',
      (String q) {
        final meta = const BookMeta(issue: '');
        final query = MetaSearchQuery(issue: q);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );

    // --- series true ケース ---
    Glados2<String, String>(
      any.nonEmptyLetters,
      any.letters,
      ExploreConfig(numRuns: 100),
    ).test(
      'series: v に q が含まれるとき matches は true',
      (String q, String suffix) {
        final v = q + suffix;
        final meta = BookMeta(series: v);
        final query = MetaSearchQuery(series: q);
        expect(BookMetaSearchService.matches(meta, query), isTrue);
      },
    );

    // --- series false ケース ---
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'series: v が空文字列で q が非空なら matches は false',
      (String q) {
        final meta = const BookMeta(series: '');
        final query = MetaSearchQuery(series: q);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 3: tags のカンマ分割部分一致マッチング
  // Validates: Requirements 6.3
  // ---------------------------------------------------------------------------
  group('Property 3: tags のカンマ分割部分一致マッチング', () {
    // true ケース: q 自身をタグとして追加 → 必ず一致
    Glados2<String, List<String>>(
      any.nonEmptyLetters,
      any.list(any.letters),
      ExploreConfig(numRuns: 100),
    ).test(
      'タグリストに q が含まれれば matches は true',
      (String q, List<String> otherTags) {
        final allTags = [q, ...otherTags];
        final tags = allTags.join(',');
        final meta = BookMeta(tags: tags);
        final query = MetaSearchQuery(tags: q);
        expect(BookMetaSearchService.matches(meta, query), isTrue);
      },
    );

    // false ケース: tags が空文字列
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'tags が空文字列なら matches は false',
      (String q) {
        final meta = const BookMeta(tags: '');
        final query = MetaSearchQuery(tags: q);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );

    // false ケース: タグが q を含まない
    // 戦略: タグを固定文字 "x"、クエリを "xy" にすれば "x".contains("xy") = false
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'q + 余分な文字を q として渡すとタグが一致しない',
      (String base) {
        // tag = base、query = base + uniqueSuffix（base より長い）
        final uniqueSuffix = '\u0001'; // タグには含まれない文字
        final tag = base;
        final q = base + uniqueSuffix;
        // base + uniqueSuffix は tag より長いので tag.contains(q) = false
        final meta = BookMeta(tags: tag);
        final query = MetaSearchQuery(tags: q);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 4: class の完全一致マッチング
  // Validates: Requirements 6.4
  // ---------------------------------------------------------------------------
  group('Property 4: class の完全一致マッチング', () {
    // true ケース: 同一文字列
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'meta.clazz と query.clazz が同一なら matches は true',
      (String clazz) {
        final meta = BookMeta(clazz: clazz);
        final query = MetaSearchQuery(clazz: clazz);
        expect(BookMetaSearchService.matches(meta, query), isTrue);
      },
    );

    // false ケース: meta.clazz が空で query.clazz が非空
    Glados<String>(
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'meta.clazz が空で query.clazz が非空なら matches は false',
      (String queryClazz) {
        final meta = const BookMeta(clazz: '');
        final query = MetaSearchQuery(clazz: queryClazz);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );

    // false ケース: meta.clazz と query.clazz が異なる
    // 戦略: query.clazz = meta.clazz + nonEmpty suffix → 必ず異なる
    Glados2<String, String>(
      any.letters,
      any.nonEmptyLetters,
      ExploreConfig(numRuns: 100),
    ).test(
      'meta.clazz と query.clazz が異なれば matches は false',
      (String metaClazz, String suffix) {
        final queryClazz = metaClazz + suffix;
        if (metaClazz.toLowerCase() == queryClazz.toLowerCase()) return;
        final meta = BookMeta(clazz: metaClazz);
        final query = MetaSearchQuery(clazz: queryClazz);
        expect(BookMetaSearchService.matches(meta, query), isFalse);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 5: 空クエリフィールドはそのフィールドの条件を評価しない
  // Validates: Requirements 6.5
  // ---------------------------------------------------------------------------
  group('Property 5: 空クエリフィールドはそのフィールドの条件を評価しない', () {
    // author クエリが空: meta.author の値が変わっても結果は変わらない
    Glados<BookMeta>(
      any.bookMeta,
      ExploreConfig(numRuns: 100),
    ).test(
      'author クエリが空なら meta.author の違いは結果に影響しない',
      (BookMeta meta) {
        const query = MetaSearchQuery(author: '');
        final metaWithAuthor = meta.copyWith(author: 'some_author');
        final metaWithoutAuthor = meta.copyWith(author: '');
        expect(
          BookMetaSearchService.matches(metaWithAuthor, query),
          equals(BookMetaSearchService.matches(metaWithoutAuthor, query)),
        );
      },
    );

    // tags クエリが空: meta.tags の値が変わっても結果は変わらない
    Glados<BookMeta>(
      any.bookMeta,
      ExploreConfig(numRuns: 100),
    ).test(
      'tags クエリが空なら meta.tags の違いは結果に影響しない',
      (BookMeta meta) {
        const query = MetaSearchQuery(tags: '');
        final metaWithTags = meta.copyWith(tags: 'tag1,tag2');
        final metaWithoutTags = meta.copyWith(tags: '');
        expect(
          BookMetaSearchService.matches(metaWithTags, query),
          equals(BookMetaSearchService.matches(metaWithoutTags, query)),
        );
      },
    );

    // issue クエリが空: meta.issue の値が変わっても結果は変わらない
    Glados<BookMeta>(
      any.bookMeta,
      ExploreConfig(numRuns: 100),
    ).test(
      'issue クエリが空なら meta.issue の違いは結果に影響しない',
      (BookMeta meta) {
        const query = MetaSearchQuery(issue: '');
        final metaWithIssue = meta.copyWith(issue: 'Vol.1');
        final metaWithoutIssue = meta.copyWith(issue: '');
        expect(
          BookMetaSearchService.matches(metaWithIssue, query),
          equals(BookMetaSearchService.matches(metaWithoutIssue, query)),
        );
      },
    );

    // clazz クエリが空: meta.clazz の値が変わっても結果は変わらない
    Glados<BookMeta>(
      any.bookMeta,
      ExploreConfig(numRuns: 100),
    ).test(
      'clazz クエリが空なら meta.clazz の違いは結果に影響しない',
      (BookMeta meta) {
        const query = MetaSearchQuery(clazz: '');
        final metaWithClazz = meta.copyWith(clazz: 'comic-book');
        final metaWithoutClazz = meta.copyWith(clazz: '');
        expect(
          BookMetaSearchService.matches(metaWithClazz, query),
          equals(BookMetaSearchService.matches(metaWithoutClazz, query)),
        );
      },
    );

    // series クエリが空: meta.series の値が変わっても結果は変わらない
    Glados<BookMeta>(
      any.bookMeta,
      ExploreConfig(numRuns: 100),
    ).test(
      'series クエリが空なら meta.series の違いは結果に影響しない',
      (BookMeta meta) {
        const query = MetaSearchQuery(series: '');
        final metaWithSeries = meta.copyWith(series: 'some_series');
        final metaWithoutSeries = meta.copyWith(series: '');
        expect(
          BookMetaSearchService.matches(metaWithSeries, query),
          equals(BookMetaSearchService.matches(metaWithoutSeries, query)),
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 6: AND 条件の評価
  // Validates: Requirements 6.6
  // ---------------------------------------------------------------------------
  group('Property 6: AND 条件の評価', () {
    // matches が true なら各フィールドを単独評価しても全て true
    Glados2<BookMeta, MetaSearchQuery>(
      any.bookMeta,
      any.metaSearchQuery,
      ExploreConfig(numRuns: 100),
    ).test(
      'matches が true なら各非空フィールドを単独で評価しても全て true',
      (BookMeta meta, MetaSearchQuery query) {
        final result = BookMetaSearchService.matches(meta, query);
        if (!result) return;

        if (query.author.isNotEmpty) {
          expect(
            BookMetaSearchService.matches(
                meta, MetaSearchQuery(author: query.author)),
            isTrue,
            reason: 'author の条件が単独で false になっている',
          );
        }
        if (query.tags.isNotEmpty) {
          expect(
            BookMetaSearchService.matches(
                meta, MetaSearchQuery(tags: query.tags)),
            isTrue,
            reason: 'tags の条件が単独で false になっている',
          );
        }
        if (query.issue.isNotEmpty) {
          expect(
            BookMetaSearchService.matches(
                meta, MetaSearchQuery(issue: query.issue)),
            isTrue,
            reason: 'issue の条件が単独で false になっている',
          );
        }
        if (query.clazz.isNotEmpty) {
          expect(
            BookMetaSearchService.matches(
                meta, MetaSearchQuery(clazz: query.clazz)),
            isTrue,
            reason: 'clazz の条件が単独で false になっている',
          );
        }
        if (query.series.isNotEmpty) {
          expect(
            BookMetaSearchService.matches(
                meta, MetaSearchQuery(series: query.series)),
            isTrue,
            reason: 'series の条件が単独で false になっている',
          );
        }
      },
    );

    // いずれかのフィールドが単独で false なら matches も false
    Glados2<BookMeta, MetaSearchQuery>(
      any.bookMeta,
      any.metaSearchQuery,
      ExploreConfig(numRuns: 100),
    ).test(
      'いずれかの非空フィールドが単独で false なら matches も false',
      (BookMeta meta, MetaSearchQuery query) {
        bool anyFieldFalse = false;

        if (query.author.isNotEmpty &&
            !BookMetaSearchService.matches(
                meta, MetaSearchQuery(author: query.author))) {
          anyFieldFalse = true;
        }
        if (query.tags.isNotEmpty &&
            !BookMetaSearchService.matches(
                meta, MetaSearchQuery(tags: query.tags))) {
          anyFieldFalse = true;
        }
        if (query.issue.isNotEmpty &&
            !BookMetaSearchService.matches(
                meta, MetaSearchQuery(issue: query.issue))) {
          anyFieldFalse = true;
        }
        if (query.clazz.isNotEmpty &&
            !BookMetaSearchService.matches(
                meta, MetaSearchQuery(clazz: query.clazz))) {
          anyFieldFalse = true;
        }
        if (query.series.isNotEmpty &&
            !BookMetaSearchService.matches(
                meta, MetaSearchQuery(series: query.series))) {
          anyFieldFalse = true;
        }

        if (anyFieldFalse) {
          expect(
            BookMetaSearchService.matches(meta, query),
            isFalse,
            reason: '単独で false のフィールドがあれば AND 全体も false',
          );
        }
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 7: 全空クエリで全件返す
  // Validates: Requirements 6.7
  // ---------------------------------------------------------------------------
  group('Property 7: 全空クエリで全件返す', () {
    Glados<List<BookMeta>>(
      any.list(any.bookMeta),
      ExploreConfig(numRuns: 100),
    ).test(
      '全フィールドが空のクエリで search すると全 Book が返される',
      (List<BookMeta> metas) {
        if (metas.isEmpty) {
          const bookList = BookList(id: 'l', name: 'L', books: []);
          final result = BookMetaSearchService.search(
              [bookList], const {}, const MetaSearchQuery());
          expect(result.length, equals(0));
          return;
        }
        final (bookList, metaMap) = makeBookListWithMeta(metas);
        const query = MetaSearchQuery(); // 全空
        final result =
            BookMetaSearchService.search([bookList], metaMap, query);
        expect(result.length, equals(metas.length));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Property 8: フィルタリングの単調性（結果件数 ≤ 入力件数）
  // Validates: Requirements 6.8
  // ---------------------------------------------------------------------------
  group('Property 8: フィルタリングの単調性（結果件数 ≤ 入力件数）', () {
    Glados2<List<BookMeta>, MetaSearchQuery>(
      any.list(any.bookMeta),
      any.metaSearchQuery,
      ExploreConfig(numRuns: 100),
    ).test(
      'search の結果件数は入力 Book 件数以下',
      (List<BookMeta> metas, MetaSearchQuery query) {
        if (metas.isEmpty) {
          const bookList = BookList(id: 'l', name: 'L', books: []);
          final result =
              BookMetaSearchService.search([bookList], const {}, query);
          expect(result.length, lessThanOrEqualTo(0));
          return;
        }
        final (bookList, metaMap) = makeBookListWithMeta(metas);
        final result =
            BookMetaSearchService.search([bookList], metaMap, query);
        expect(result.length, lessThanOrEqualTo(metas.length));
      },
    );
  });
}
