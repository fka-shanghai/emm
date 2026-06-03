import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/book.dart';
import '../../domain/models/book_meta.dart';
import '../../infrastructure/thumbnails/image_thumbnail_provider.dart';
import '../../infrastructure/readers/folder_book_content_reader.dart';
import '../../infrastructure/readers/zip_book_content_reader.dart';
import '../../viewmodels/providers.dart';

/// ブックのサムネイルとファイル名、削除ボタンを表示するタイル
///
/// - サムネイル表示トグルがONのときのみサムネイル（最大128×128px）を表示する
/// - サムネイル表示トグルがOFFのときはサムネイルを非表示にし、ファイル名のみ表示する
/// - サムネイル生成失敗時はプレースホルダーアイコンを表示する
/// - 削除ボタンでブックをリストから除去できる
/// - 行インデックスに応じて奇偶で背景色を切り替える（Requirements: 12.2）
/// - 設定済みの BookMeta フィールドをメタ情報行として表示する（Requirements: 3.1, 3.2）
///
/// Requirements: 4.1, 4.2, 4.3, 4.4, 12.2, 3.1, 3.2, 3.3, 3.4
class BookTile extends ConsumerWidget {
  /// 表示対象のブック
  final Book book;

  /// リスト内の行インデックス（0始まり）。奇偶行カラーの決定に使用する
  final int index;

  /// 削除ボタン押下時のコールバック
  final VoidCallback onDelete;

  const BookTile({
    super.key,
    required this.book,
    required this.index,
    required this.onDelete,
  });

  /// 行インデックスに応じて背景色を決定する（Requirements: 12.2）
  ///
  /// 奇数行: `surfaceContainerLow`、偶数行: `surface`
  Color _rowBackgroundColor(BuildContext context) {
    final theme = Theme.of(context);
    return index.isOdd
        ? theme.colorScheme.surfaceContainerLow
        : theme.colorScheme.surface;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnailVisible = ref.watch(thumbnailVisibleProvider);
    final thumbnailAsync = thumbnailVisible
        ? ref.watch(_thumbnailProvider(book))
        : null;
    final bookMetaMap = ref.watch(bookMetaMapProvider);
    final meta = bookMetaMap[book.id];

    return Container(
      color: _rowBackgroundColor(context),
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // サムネイル領域（thumbnailVisible == true のときのみ表示）
          if (thumbnailVisible)
            SizedBox(
              width: 128,
              height: 128,
              child: thumbnailAsync!.when(
                data: (bytes) => _buildThumbnail(bytes),
                loading: () => const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (e, _) => _buildPlaceholder(),
              ),
            )
          else
            const SizedBox.shrink(),
          if (thumbnailVisible) const SizedBox(width: 8),
          // ファイル名＋メタ情報行（残余幅を占有）
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  book.displayName,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                // メタ情報行（Requirements: 3.1, 3.2）
                if (meta != null && !meta.isEmpty)
                  MetaInfoRow(meta: meta),
              ],
            ),
          ),
          // 削除ボタン
          Tooltip(
            message: 'ブックを削除',
            child: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: onDelete,
              iconSize: 20,
            ),
          ),
        ],
      ),
    );
  }

  /// サムネイル画像を構築する
  ///
  /// [bytes] が null の場合（生成失敗）はプレースホルダーを表示する（Requirements: 4.3）
  Widget _buildThumbnail(Uint8List? bytes) {
    if (bytes == null) {
      return _buildPlaceholder();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        width: 128,
        height: 128,
        errorBuilder: (context, error, _) => _buildPlaceholder(),
      ),
    );
  }

  /// サムネイル生成失敗時のプレースホルダーアイコンを構築する（Requirements: 4.3）
  Widget _buildPlaceholder() {
    return const Icon(Icons.broken_image, size: 40, color: Colors.grey);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MetaInfoRow ウィジェット
// ─────────────────────────────────────────────────────────────────────────────

/// 設定済みの BookMeta フィールドを1行（折り返しあり）で表示するウィジェット
///
/// - meta.isEmpty が true の場合は呼び出し元で表示しないこと（Requirements: 3.2）
/// - 各フィールドは非空の場合のみ表示する（Requirements: 3.1）
/// - clazz フィールドは値をそのままラベルとして表示する（Requirements: 3.3）
/// - tags フィールドはカンマ区切りのまま表示する（Requirements: 3.4）
///
/// Requirements: 3.1, 3.2, 3.3, 3.4
class MetaInfoRow extends StatelessWidget {
  /// 表示対象のメタ情報（isEmpty == false であること）
  final BookMeta meta;

  const MetaInfoRow({super.key, required this.meta});

  @override
  Widget build(BuildContext context) {
    // 設定済みフィールドを「ラベル: 値」形式でリストアップする
    final parts = <String>[];

    if (meta.author.isNotEmpty) parts.add('著者: ${meta.author}');
    if (meta.issue.isNotEmpty) parts.add('号数: ${meta.issue}');
    if (meta.series.isNotEmpty) parts.add('シリーズ: ${meta.series}');
    // class フィールドは値をそのままラベルとして表示する（Requirements: 3.3）
    if (meta.clazz.isNotEmpty) parts.add(meta.clazz);
    // tags はカンマ区切りのまま表示する（Requirements: 3.4）
    if (meta.tags.isNotEmpty) parts.add(meta.tags);

    if (parts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 2.0),
      child: Text(
        parts.join('  '),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// サムネイル取得用 FutureProvider.family
// ─────────────────────────────────────────────────────────────────────────────

/// ブックのサムネイルを非同期取得する FutureProvider.family
///
/// - BookType に応じて適切な BookContentReader を選択する
/// - ImageThumbnailProvider を使ってサムネイルを生成する
/// - 生成失敗時は null を返す（Requirements: 4.3）
final _thumbnailProvider = FutureProvider.family<Uint8List?, Book>((
  ref,
  book,
) async {
  final provider = switch (book.type) {
    BookType.folder => ImageThumbnailProvider(const FolderBookContentReader()),
    BookType.zip => ImageThumbnailProvider(const ZipBookContentReader()),
  };
  return provider.getThumbnail(book);
});
