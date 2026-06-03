/// ZIPファイルに関するカスタム例外クラスの定義。

/// ZIPファイルが破損している場合にスローされる例外
class ZipCorruptedException implements Exception {
  final String message;
  const ZipCorruptedException(
    [this.message = 'ZIPファイルが破損しています']
  );

  @override
  String toString() => 'ZipCorruptedException: $message';
}

/// ZIPファイルがパスワード保護されている場合にスローされる例外
class PasswordProtectedZipException implements Exception {
  final String message;
  const PasswordProtectedZipException(
    [this.message = 'パスワード付きZIPはサポートされていません']
  );

  @override
  String toString() => 'PasswordProtectedZipException: $message';
}
