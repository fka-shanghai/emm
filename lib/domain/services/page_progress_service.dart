// lib/domain/services/page_progress_service.dart

/// 進捗バーの value を算出する純粋関数
///
/// ブック未選択または totalPages == 0 のとき null（非活性）を返す。
/// totalPages == 1 のとき 1.0 を返す。
/// それ以外は currentIndex / (totalPages - 1) を返す。
///
/// Validates: Requirements 13.3, 13.5
double? computeProgressValue(int currentIndex, int totalPages) {
  if (totalPages == 0) return null;
  if (totalPages == 1) return 1.0;
  return currentIndex / (totalPages - 1);
}

/// クリック位置からページインデックスを算出する純粋関数
///
/// clamp(round(clickX / width * (totalPages - 1)), 0, totalPages - 1) を返す。
/// totalPages <= 1 の場合はゼロ除算を防ぐため 0 を返す。
///
/// Validates: Requirements 13.9, 13.10
int clickToPageIndex(double clickX, double width, int totalPages) {
  if (totalPages <= 1) return 0;
  return (clickX / width * (totalPages - 1)).round().clamp(0, totalPages - 1);
}
