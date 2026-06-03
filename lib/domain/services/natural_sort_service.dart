import '../models/image_entry.dart';

/// 自然順ソートを提供するステートレスな純粋関数サービス。
///
/// - 数字部分は数値として比較する（例: "img2" < "img10"）
/// - 文字部分は大文字小文字区別なし辞書順で比較する
/// - フォルダ（パスにセパレーターを含む）はファイルより優先される
///
/// Requirements: 5.1, 5.2, 5.3
class NaturalSortService {
  NaturalSortService._();

  /// [entries] を自然順・フォルダ優先でソートした新しいリストを返す。
  ///
  /// 元のリストは変更しない（純粋関数）。
  static List<ImageEntry> sort(List<ImageEntry> entries) {
    final sorted = List<ImageEntry>.from(entries);
    sorted.sort((a, b) => compareRelativePaths(a.relativePath, b.relativePath));
    return sorted;
  }

  /// パスの文字列リストを自然順・フォルダ優先でソートした新しいリストを返す。
  ///
  /// [foldersFirst] が `true`（デフォルト）の場合、フォルダパス（パスにセパレーターを含む）を
  /// ルートのファイルより前に配置する。
  /// 元のリストは変更しない（純粋関数）。
  ///
  /// Requirements: 5.1, 5.2, 5.3
  static List<String> sortPaths(
    List<String> paths, {
    bool foldersFirst = true,
  }) {
    final sorted = List<String>.from(paths);
    if (foldersFirst) {
      sorted.sort(compareRelativePaths);
    } else {
      sorted.sort(_compareNatural);
    }
    return sorted;
  }

  /// 任意の型 [T] のエントリリストを、[getPath] で取得したパスを使って
  /// 自然順・フォルダ優先でソートした新しいリストを返す。
  ///
  /// [foldersFirst] が `true`（デフォルト）の場合、フォルダパスをファイルより前に配置する。
  /// 元のリストは変更しない（純粋関数）。
  ///
  /// Requirements: 5.1, 5.2, 5.3
  static List<T> sortEntries<T>(
    List<T> entries,
    String Function(T) getPath, {
    bool foldersFirst = true,
  }) {
    final sorted = List<T>.from(entries);
    if (foldersFirst) {
      sorted.sort((a, b) => compareRelativePaths(getPath(a), getPath(b)));
    } else {
      sorted.sort((a, b) => _compareNatural(getPath(a), getPath(b)));
    }
    return sorted;
  }

  /// 2つの相対パスを自然順・フォルダ優先で比較する。
  ///
  /// 戻り値は [Comparator] の規約に従う（負: a < b, 0: a == b, 正: a > b）。
  static int compareRelativePaths(String a, String b) {
    final segmentsA = _splitPath(a);
    final segmentsB = _splitPath(b);

    final depthA = segmentsA.length;
    final depthB = segmentsB.length;

    // 共通の親セグメントを自然順で比較する
    final commonLength = depthA < depthB ? depthA : depthB;
    for (var i = 0; i < commonLength - 1; i++) {
      final cmp = _compareNatural(segmentsA[i], segmentsB[i]);
      if (cmp != 0) return cmp;
    }

    // 共通の親が同じ場合、フォルダ（より深い階層）をファイルより優先する。
    if (depthA != depthB) {
      // 共通親セグメントが一致しているか確認
      bool sameParent = true;
      for (var i = 0; i < commonLength - 1; i++) {
        if (_compareNatural(segmentsA[i], segmentsB[i]) != 0) {
          sameParent = false;
          break;
        }
      }
      if (sameParent) {
        // 深い方（フォルダ内）が先
        return depthA > depthB ? -1 : 1;
      }
    }

    // 最終セグメント（ファイル名）を自然順で比較する
    return _compareNatural(segmentsA.last, segmentsB.last);
  }

  /// パスをセグメントのリストに分割する。
  ///
  /// 例: "a/b/c.jpg" → ["a", "b", "c.jpg"]
  /// 例: "a\\b\\c.jpg" → ["a", "b", "c.jpg"]
  static List<String> _splitPath(String path) {
    final segments = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < path.length; i++) {
      final char = path[i];
      if (char == '/' || char == r'\') {
        if (buffer.isNotEmpty) {
          segments.add(buffer.toString());
          buffer.clear();
        }
      } else {
        buffer.write(char);
      }
    }
    if (buffer.isNotEmpty) {
      segments.add(buffer.toString());
    }
    return segments.isEmpty ? [path] : segments;
  }

  /// 2つの文字列を自然順（数字部分は数値比較、文字部分は大文字小文字区別なし）で比較する。
  static int _compareNatural(String a, String b) {
    final tokensA = _tokenize(a);
    final tokensB = _tokenize(b);

    final len = tokensA.length < tokensB.length ? tokensA.length : tokensB.length;
    for (var i = 0; i < len; i++) {
      final cmp = _compareTokens(tokensA[i], tokensB[i]);
      if (cmp != 0) return cmp;
    }

    return tokensA.length.compareTo(tokensB.length);
  }

  /// 文字列を数字トークンと非数字トークンに分割する。
  ///
  /// 例: "img10abc" → ["img", "10", "abc"]
  static List<String> _tokenize(String s) {
    if (s.isEmpty) return [''];
    final tokens = <String>[];
    final buffer = StringBuffer();
    bool? lastWasDigit;

    for (var i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      final isDigit = code >= 48 && code <= 57; // '0'..'9'
      if (lastWasDigit != null && isDigit != lastWasDigit) {
        tokens.add(buffer.toString());
        buffer.clear();
      }
      buffer.write(s[i]);
      lastWasDigit = isDigit;
    }
    if (buffer.isNotEmpty) {
      tokens.add(buffer.toString());
    }
    return tokens;
  }

  /// 2つのトークンを比較する。
  ///
  /// 両方が数字トークンなら数値比較、それ以外は大文字小文字区別なし辞書順。
  static int _compareTokens(String a, String b) {
    final aIsNum = _isNumeric(a);
    final bIsNum = _isNumeric(b);

    if (aIsNum && bIsNum) {
      // 数値比較（先頭ゼロを無視するため整数として比較）
      final numA = int.parse(a);
      final numB = int.parse(b);
      return numA.compareTo(numB);
    }

    // 文字部分は大文字小文字区別なし辞書順
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  /// 文字列が数字のみで構成されているか判定する。
  static bool _isNumeric(String s) {
    if (s.isEmpty) return false;
    for (var i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code < 48 || code > 57) return false;
    }
    return true;
  }
}
