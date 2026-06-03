/// ナビゲーションサービス
///
/// ブック内の画像インデックスを計算する純粋関数を提供する。
/// ステートレスな静的メソッドとして実装し、ループ（ラップアラウンド）をサポートする。
class NavigationService {
  NavigationService._();

  /// 次のインデックスを返す。
  ///
  /// [current] 現在のインデックス（0 ≤ current < total）
  /// [total] 総ページ数（total ≥ 1）
  ///
  /// 最後のページ（current == total - 1）の場合は先頭（0）に戻る。
  static int nextIndex(int current, int total) {
    assert(total >= 1, 'total must be >= 1');
    assert(current >= 0 && current < total, 'current must be in [0, total)');
    return (current + 1) % total;
  }

  /// 前のインデックスを返す。
  ///
  /// [current] 現在のインデックス（0 ≤ current < total）
  /// [total] 総ページ数（total ≥ 1）
  ///
  /// 先頭のページ（current == 0）の場合は最後（total - 1）に移動する。
  static int prevIndex(int current, int total) {
    assert(total >= 1, 'total must be >= 1');
    assert(current >= 0 && current < total, 'current must be in [0, total)');
    return (current - 1 + total) % total;
  }

  /// ローディング中の次ページインデックスを返す。
  ///
  /// [current] が [availableCount] - 1 の場合は移動せず [current] を返す
  /// （ラップアラウンドなし）。
  static int nextIndexDuringLoading(int current, int availableCount) {
    assert(availableCount >= 1);
    if (current >= availableCount - 1) return current;
    return current + 1;
  }

  /// ローディング中の前ページインデックスを返す。
  ///
  /// [current] が 0 の場合は移動せず 0 を返す（ラップアラウンドなし）。
  static int prevIndexDuringLoading(int current) {
    if (current <= 0) return 0;
    return current - 1;
  }

  /// 先頭ページのインデックスを返す。
  ///
  /// [current] 現在のインデックス（未使用）
  /// [total] 総ページ数（未使用）
  ///
  /// 常に `0` を返す。
  static int jumpToFirst(int current, int total) {
    return 0;
  }

  /// 最終ページのインデックスを返す。
  ///
  /// [current] 現在のインデックス（未使用）
  /// [total] 総ページ数（total ≥ 1）
  ///
  /// 常に `total - 1` を返す。
  static int jumpToLast(int current, int total) {
    return total - 1;
  }

  /// 指定ページ番号（1始まり）をインデックス（0始まり）に変換してクランプした値を返す。
  ///
  /// [input] ユーザー入力のページ番号（1始まり）
  /// [total] 総ページ数（total ≥ 1）
  ///
  /// `input - 1` を `[0, total - 1]` の範囲にクランプして返す。
  static int clampedJumpToPage(int input, int total) {
    return (input - 1).clamp(0, total - 1);
  }
}
