import '../models/toc_entry.dart';

/// 目次サービス
///
/// 目次エントリの操作に関する純粋関数を提供する。
/// ステートレスな静的メソッドとして実装し、副作用を持たない。
class TocService {
  TocService._();

  /// 目次エントリをページ番号昇順を維持しながら挿入する。
  ///
  /// [list] 現在の目次リスト（pageIndex 昇順であること）
  /// [entry] 挿入する目次エントリ
  ///
  /// 新しいリストを返す（元のリストは変更しない）。
  /// 同じ pageIndex を持つエントリが存在する場合、その後ろに挿入する。
  static List<TocEntry> insertTocEntry(List<TocEntry> list, TocEntry entry) {
    final result = List<TocEntry>.from(list);
    // 挿入位置を二分探索で求める（同じ pageIndex の場合は後ろに挿入）
    int low = 0;
    int high = result.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (result[mid].pageIndex <= entry.pageIndex) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    result.insert(low, entry);
    return result;
  }

  /// 指定した ID の目次エントリを削除する。
  ///
  /// [list] 現在の目次リスト
  /// [entryId] 削除する目次エントリの ID
  ///
  /// 新しいリストを返す（元のリストは変更しない）。
  /// 指定した ID が存在しない場合は元のリストと同じ内容のリストを返す。
  static List<TocEntry> removeTocEntry(List<TocEntry> list, String entryId) {
    return list.where((e) => e.id != entryId).toList();
  }
}
