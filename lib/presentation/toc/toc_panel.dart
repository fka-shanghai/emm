import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/toc_entry.dart';
import '../../viewmodels/providers.dart';
import 'toc_entry_tile.dart';

/// 目次パネル（左ペイン）
///
/// - 選択中ブックの目次エントリを ListView で表示する
/// - 各エントリは TocEntryTile を使って表示する
/// - エントリクリックで対応ページに移動する
/// - ブック未選択時は空状態を表示する
/// - 目次が空の場合は案内メッセージを表示する
/// - パネル全体を `DropTarget` でラップし、ドロップイベントを受け付けるが何も処理しない（Requirements: 1.10）
///
/// Fキーによる目次追加は MainScaffold の Shortcuts/Actions で一元管理される。
///
/// Requirements: 9.1, 9.2, 9.3, 9.4, 9.10
class TocPanel extends ConsumerStatefulWidget {
  const TocPanel({super.key});

  @override
  ConsumerState<TocPanel> createState() => _TocPanelState();
}

class _TocPanelState extends ConsumerState<TocPanel> {
  /// 選択中の目次エントリID（ハイライト表示用）
  String? _selectedEntryId;

  @override
  Widget build(BuildContext context) {
    // ブックが切り替わったとき _selectedEntryId をリセットする（Requirements: 9.10）
    ref.listen(selectedBookProvider, (previous, next) {
      if (previous?.id != next?.id) {
        setState(() {
          _selectedEntryId = null;
        });
      }
    });

    final selectedBook = ref.watch(selectedBookProvider);
    final tocEntries = ref.watch(tocProvider);

    // ドロップイベントを受け付けるが何も処理しない（Requirements: 1.10）
    return DropTarget(
      onDragDone: _onDragDone,
      child: Container(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: selectedBook == null
            ? _buildNoBookState(context)
            : tocEntries.isEmpty
                ? _buildEmptyTocState(context)
                : _buildTocList(context, tocEntries),
      ),
    );
  }

  /// ドロップを無視するハンドラー（何も処理しない）
  ///
  /// 目次パネルへのドロップは仕様上無視する（Requirements: 1.10）。
  void _onDragDone(DropDoneDetails details) {
    // intentionally empty — drops on the TOC panel are ignored
  }

  /// ブック未選択時の空状態を表示する（Requirements: 9.1）
  Widget _buildNoBookState(BuildContext context) {
    return const Center(
      child: Text(
        'ブックが選択されていません',
        style: TextStyle(color: Colors.white54),
        textAlign: TextAlign.center,
      ),
    );
  }

  /// 目次が空の場合の案内メッセージを表示する
  Widget _buildEmptyTocState(BuildContext context) {
    return const Center(
      child: Text(
        '目次がありません\nFキーで現在ページを追加',
        style: TextStyle(color: Colors.white54),
        textAlign: TextAlign.center,
      ),
    );
  }

  /// 目次エントリのリストを表示する（Requirements: 9.4, 9.5）
  Widget _buildTocList(BuildContext context, List<TocEntry> entries) {
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return TocEntryTile(
          entry: entry,
          index: index,
          isSelected: entry.id == _selectedEntryId,
          onTap: () => _onEntryTap(entry),
          onEdit: (newTitle) => _onEntryEdit(entry, newTitle),
          onDelete: () => _onEntryDelete(entry),
        );
      },
    );
  }

  /// 目次エントリタップ時の処理（Requirements: 9.4, 9.5）
  void _onEntryTap(TocEntry entry) {
    setState(() {
      _selectedEntryId = entry.id;
    });
    ref.read(currentPageIndexProvider.notifier).setIndex(entry.pageIndex);
  }

  /// 目次エントリ編集時の処理
  Future<void> _onEntryEdit(TocEntry entry, String newTitle) async {
    final selectedBook = ref.read(selectedBookProvider);
    if (selectedBook == null) return;

    final updatedEntry = entry.copyWith(title: newTitle);
    await ref.read(appStateProvider.notifier).updateTocEntry(selectedBook.id, updatedEntry);
  }

  /// 目次エントリ削除時の処理
  Future<void> _onEntryDelete(TocEntry entry) async {
    final selectedBook = ref.read(selectedBookProvider);
    if (selectedBook == null) return;

    if (_selectedEntryId == entry.id) {
      setState(() {
        _selectedEntryId = null;
      });
    }

    await ref.read(appStateProvider.notifier).removeTocEntry(selectedBook.id, entry.id);
  }
}
