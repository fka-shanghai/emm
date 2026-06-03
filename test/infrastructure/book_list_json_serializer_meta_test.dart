// Feature: book-meta-search, Property 1: BookMeta シリアライズのラウンドトリップ
import 'package:glados/glados.dart';
import 'package:emm/domain/models/book_meta.dart';
import 'package:test/test.dart';

// BookMeta の任意生成
extension AnyBookMeta on Any {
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
}

void main() {
  group('Property 1: BookMeta シリアライズのラウンドトリップ', () {
    Glados(any.bookMeta, ExploreConfig(numRuns: 100)).test(
      'toJson then fromJson returns equivalent object',
      (meta) {
        final json = meta.toJson();
        final restored = BookMeta.fromJson(json);
        expect(restored, equals(meta));
      },
    );
  });
}
