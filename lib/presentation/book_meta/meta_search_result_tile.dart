/// メタ情報横断検索の結果1件を表示するリストタイルウィジェット。
import 'package:flutter/material.dart';

import '../../domain/models/book_meta.dart';
import '../../domain/models/meta_search_result_item.dart';

/// MetaSearchResult リストの1件を表示するタイル
///
/// - displayName（ブック名）
/// - 所属 BookList 名
/// - 一致したメタ情報フィールドの内容
///
/// Requirements: 4.12, 4.13
class MetaSearchResultTile extends StatelessWidget {
  /// 表示する検索結果アイテム
  final MetaSearchResultItem item;

  /// タップ時のコールバック
  final VoidCallback? onTap;

  const MetaSearchResultTile({
    super.key,
    required this.item,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = item.meta;

    return ListTile(
      title: Text(
        item.book.displayName,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 所属 BookList 名（Requirements: 4.12）
          Text(
            item.bookList.name,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          // 一致したメタ情報フィールドの内容（Requirements: 4.12）
          _MetaFieldsRow(meta: meta),
        ],
      ),
      isThreeLine: true,
      onTap: onTap,
    );
  }
}

/// 設定済みメタ情報フィールドをチップ形式で横並び表示するウィジェット
class _MetaFieldsRow extends StatelessWidget {
  final BookMeta meta;

  const _MetaFieldsRow({required this.meta});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chips = <Widget>[];

    if (meta.author.isNotEmpty) {
      chips.add(_fieldChip(context, '著者', meta.author));
    }
    if (meta.tags.isNotEmpty) {
      chips.add(_fieldChip(context, 'タグ', meta.tags));
    }
    if (meta.issue.isNotEmpty) {
      chips.add(_fieldChip(context, '号数', meta.issue));
    }
    if (meta.clazz.isNotEmpty) {
      chips.add(_fieldChip(context, '種別', meta.clazz));
    }
    if (meta.series.isNotEmpty) {
      chips.add(_fieldChip(context, 'シリーズ', meta.series));
    }

    if (chips.isEmpty) {
      return Text(
        '（メタ情報なし）',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 2,
      children: chips,
    );
  }

  Widget _fieldChip(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label: $value',
        style: theme.textTheme.labelSmall,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    );
  }
}
