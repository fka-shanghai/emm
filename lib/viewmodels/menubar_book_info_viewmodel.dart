/// メニューバーのブック情報表示用 ViewModel
///
/// 純粋関数のみで構成され、状態を持たない。
/// テスト容易性のため、UI から分離してロジックを集約する。
class MenuBarBookInfoViewModel {
  const MenuBarBookInfoViewModel();

  /// PageIndicator の表示文字列を生成する
  ///
  /// - [currentIndex]: 0始まりの現在ページインデックス
  /// - [totalImages]: 現在表示可能な画像数
  /// - [isLoading]: ZIPプログレッシブ読み込み中かどうか
  ///
  /// 表示は1始まり。isLoading が true の場合は「N / M+（処理中）」形式。
  String buildPageIndicatorText({
    required int currentIndex,
    required int totalImages,
    required bool isLoading,
  }) {
    final displayPage = currentIndex + 1;
    if (isLoading) {
      return '$displayPage / $totalImages+（処理中）';
    } else {
      return '$displayPage / $totalImages';
    }
  }

  /// ImageFileName の表示文字列を生成する
  ///
  /// [relativePath] からパス区切り文字（`/` または `\`）で分割し、
  /// 末尾要素を返す。空文字列の場合は空文字列を返す。
  String buildImageFileName(String relativePath) {
    if (relativePath.isEmpty) {
      return '';
    }
    final parts = relativePath.split(RegExp(r'[/\\]'));
    return parts.last;
  }

  /// BookFileName の表示文字列を生成する
  ///
  /// [displayName] が255文字を超える場合は先頭255文字 + 「…」を返す。
  String buildBookFileName(String displayName) {
    if (displayName.length <= 255) {
      return displayName;
    }
    return '${displayName.substring(0, 255)}…';
  }
}
