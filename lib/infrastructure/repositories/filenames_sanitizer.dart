/// ブックリスト名をファイルシステムで使用可能なファイル名に変換するユーティリティ。

/// ファイル名のサニタイズ
class FilenamesSanitizer {
  /// ブックリスト名をファイルシステムで使用可能なファイル名に変換する。
  ///
  /// 禁止文字 (`/` `\` `:` `*` `?` `"` `<` `>` `|`) を `_` に置換する。
  ///
  /// 例:
  /// ```dart
  /// FilenamesSanitizer.sanitize('CG集/特別版'); // → 'CG集_特別版'
  /// FilenamesSanitizer.sanitize('A:B*C?D"E<F>G|H'); // → 'A_B_C_D_E_F_G_H'
  /// ```
  static String sanitize(String name) {
    return name.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_');
  }
}
