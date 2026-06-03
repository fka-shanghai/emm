import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:emm/domain/models/book.dart';
import 'package:emm/domain/services/book_validator.dart';

void main() {
  group('BookValidator', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('book_validator_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    group('validate()', () {
      test('フォルダパスはValidBook(folder)を返す', () {
        final result = BookValidator.validate(tempDir.path);
        expect(result, isA<ValidBook>());
        expect((result as ValidBook).type, equals(BookType.folder));
      });

      test('存在するZIPファイルパスはValidBook(zip)を返す', () {
        final zipFile = File('${tempDir.path}/test.zip')..createSync();
        final result = BookValidator.validate(zipFile.path);
        expect(result, isA<ValidBook>());
        expect((result as ValidBook).type, equals(BookType.zip));
      });

      test('存在しないZIPパス（拡張子.zip）はValidBook(zip)を返す', () {
        // ZIPはファイルシステムの存在確認なしに拡張子のみで判定する
        final result = BookValidator.validate('/nonexistent/path/archive.zip');
        expect(result, isA<ValidBook>());
        expect((result as ValidBook).type, equals(BookType.zip));
      });

      test('.ZIP（大文字）はValidBook(zip)を返す', () {
        final result = BookValidator.validate('/some/path/ARCHIVE.ZIP');
        expect(result, isA<ValidBook>());
        expect((result as ValidBook).type, equals(BookType.zip));
      });

      test('.Zip（混在大文字小文字）はValidBook(zip)を返す', () {
        final result = BookValidator.validate('/some/path/archive.Zip');
        expect(result, isA<ValidBook>());
        expect((result as ValidBook).type, equals(BookType.zip));
      });

      test('テキストファイルはInvalidBookを返す', () {
        final txtFile = File('${tempDir.path}/readme.txt')..createSync();
        final result = BookValidator.validate(txtFile.path);
        expect(result, isA<InvalidBook>());
        expect((result as InvalidBook).path, equals(txtFile.path));
      });

      test('JPEGファイルはInvalidBookを返す', () {
        final result = BookValidator.validate('/some/path/image.jpg');
        expect(result, isA<InvalidBook>());
      });

      test('MP4ファイルはInvalidBookを返す', () {
        final result = BookValidator.validate('/some/path/video.mp4');
        expect(result, isA<InvalidBook>());
      });

      test('EXEファイルはInvalidBookを返す', () {
        final result = BookValidator.validate('/some/path/program.exe');
        expect(result, isA<InvalidBook>());
      });

      test('拡張子なしファイルはInvalidBookを返す', () {
        final result = BookValidator.validate('/some/path/noextension');
        expect(result, isA<InvalidBook>());
      });

      test('空文字列はInvalidBookを返す', () {
        final result = BookValidator.validate('');
        expect(result, isA<InvalidBook>());
      });

      test('フォルダが存在しない場合、.zipでなければInvalidBookを返す', () {
        final result = BookValidator.validate('/nonexistent/path/folder');
        expect(result, isA<InvalidBook>());
      });
    });

    group('isFolder()', () {
      test('存在するディレクトリはtrueを返す', () {
        expect(BookValidator.isFolder(tempDir.path), isTrue);
      });

      test('存在しないパスはfalseを返す', () {
        expect(BookValidator.isFolder('/nonexistent/path'), isFalse);
      });

      test('ファイルパスはfalseを返す', () {
        final file = File('${tempDir.path}/file.txt')..createSync();
        expect(BookValidator.isFolder(file.path), isFalse);
      });
    });

    group('isZip()', () {
      test('.zipはtrueを返す', () {
        expect(BookValidator.isZip('/path/to/archive.zip'), isTrue);
      });

      test('.ZIPはtrueを返す（大文字小文字区別なし）', () {
        expect(BookValidator.isZip('/path/to/archive.ZIP'), isTrue);
      });

      test('.Zipはtrueを返す（混在）', () {
        expect(BookValidator.isZip('/path/to/archive.Zip'), isTrue);
      });

      test('.txtはfalseを返す', () {
        expect(BookValidator.isZip('/path/to/file.txt'), isFalse);
      });

      test('拡張子なしはfalseを返す', () {
        expect(BookValidator.isZip('/path/to/file'), isFalse);
      });

      test('空文字列はfalseを返す', () {
        expect(BookValidator.isZip(''), isFalse);
      });
    });

    group('isValid()', () {
      test('存在するフォルダはtrueを返す', () {
        expect(BookValidator.isValid(tempDir.path), isTrue);
      });

      test('.zipパスはtrueを返す', () {
        expect(BookValidator.isValid('/path/to/archive.zip'), isTrue);
      });

      test('非対応ファイルはfalseを返す', () {
        expect(BookValidator.isValid('/path/to/file.txt'), isFalse);
      });

      test('存在しない非ZIPパスはfalseを返す', () {
        expect(BookValidator.isValid('/nonexistent/path'), isFalse);
      });
    });
  });
}
