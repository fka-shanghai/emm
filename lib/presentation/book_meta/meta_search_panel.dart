import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/meta_search_query.dart';
import '../../domain/models/meta_search_result_item.dart';
import '../../viewmodels/providers.dart';
import 'meta_search_result_tile.dart';

/// タイトルバーに配置するメタ情報検索アイコンボタン
///
/// タップすると [MetaSearchPanel] をダイアログとして表示する。
///
/// Requirements: 4.1
class MetaSearchButton extends StatelessWidget {
  const MetaSearchButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'メタ情報検索',
      child: InkWell(
        onTap: () => MetaSearchPanel.show(context),
        child: const SizedBox(
          width: 36,
          height: 36,
          child: Icon(Icons.manage_search, size: 18),
        ),
      ),
    );
  }
}

/// メタ情報横断検索パネル（Dialog形式）
///
/// - author・tags・issue・series のテキスト入力欄
/// - class のドロップダウン（bookClassOptions + 未指定）
/// - 検索ボタン
/// - MetaSearchResultList（検索結果一覧）
///
/// Requirements: 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 4.10,
///               4.11, 4.12, 4.13
class MetaSearchPanel extends ConsumerStatefulWidget {
  const MetaSearchPanel({super.key});

  /// ダイアログとして表示する
  ///
  /// Requirements: 4.1
  static Future<void> show(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => const MetaSearchPanel(),
    );
  }

  @override
  ConsumerState<MetaSearchPanel> createState() => _MetaSearchPanelState();
}

class _MetaSearchPanelState extends ConsumerState<MetaSearchPanel> {
  final _authorController = TextEditingController();
  final _tagsController = TextEditingController();
  final _issueController = TextEditingController();
  final _seriesController = TextEditingController();

  /// class ドロップダウンの選択値。null = 未指定
  String? _selectedClazz;

  /// 検索が1度でも実行されたかどうか（初期表示と区別するため）
  bool _hasSearched = false;

  @override
  void dispose() {
    _authorController.dispose();
    _tagsController.dispose();
    _issueController.dispose();
    _seriesController.dispose();
    super.dispose();
  }

  /// 検索を実行する
  ///
  /// Requirements: 4.4, 4.5, 4.9
  void _onSearch() {
    final query = MetaSearchQuery(
      author: _authorController.text.trim(),
      tags: _tagsController.text.trim(),
      issue: _issueController.text.trim(),
      clazz: _selectedClazz ?? '',
      series: _seriesController.text.trim(),
    );

    ref.read(metaSearchQueryProvider.notifier).update(query);
    setState(() {
      _hasSearched = true;
    });
  }

  /// ダイアログを閉じる
  void _close() {
    // クエリをリセットして閉じる
    ref.read(metaSearchQueryProvider.notifier).reset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bookClassOptions = ref.watch(bookClassOptionsProvider);

    // 現在の _selectedClazz が bookClassOptions に存在しない場合は null にリセット
    if (_selectedClazz != null && !bookClassOptions.contains(_selectedClazz)) {
      _selectedClazz = null;
    }

    return KeyboardListener(
      focusNode: FocusNode(),
      autofocus: false,
      onKeyEvent: (event) {
        // ESC キーでダイアログを閉じる
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _close();
        }
      },
      child: Dialog(
        child: SizedBox(
          width: 640,
          height: 680,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ヘッダー
              _buildHeader(context),
              const Divider(height: 1),

              // 検索フォーム
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: _buildSearchForm(context, bookClassOptions),
              ),

              // 検索ボタン
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: _buildSearchButton(),
              ),

              const Divider(height: 1),

              // 検索結果リスト
              Expanded(
                child: _MetaSearchResultList(
                  hasSearched: _hasSearched,
                  onTapItem: (MetaSearchResultItem item) {
                    // アクティブブックリストを切り替えて選択状態を更新してダイアログを閉じる
                    // Requirements: 4.13
                    ref
                        .read(appStateProvider.notifier)
                        .setActiveBookList(item.bookList.id);
                    ref
                        .read(selectedBookIdProvider.notifier)
                        .select(item.book.id);
                    ref.read(metaSearchQueryProvider.notifier).reset();
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.search),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'メタ情報検索',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _close,
            tooltip: '閉じる',
          ),
        ],
      ),
    );
  }

  Widget _buildSearchForm(BuildContext context, List<String> bookClassOptions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1行目: author / tags
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _authorController,
                label: '著者 (author)',
                onSubmitted: (_) => _onSearch(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _tagsController,
                label: 'タグ (tags)',
                hint: 'タグ名（部分一致）',
                onSubmitted: (_) => _onSearch(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 2行目: issue / class
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _issueController,
                label: '号数 (issue)',
                onSubmitted: (_) => _onSearch(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildClassDropdown(bookClassOptions),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 3行目: series
        _buildTextField(
          controller: _seriesController,
          label: 'シリーズ名 (series)',
          onSubmitted: (_) => _onSearch(),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      onSubmitted: onSubmitted,
    );
  }

  /// class ドロップダウン（bookClassOptions + 未指定）
  ///
  /// Requirements: 4.3
  Widget _buildClassDropdown(List<String> bookClassOptions) {
    return DropdownButtonFormField<String?>(
      value: _selectedClazz,
      decoration: const InputDecoration(
        labelText: '種別 (class)',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('（未指定）'),
        ),
        ...bookClassOptions.map(
          (option) => DropdownMenuItem<String?>(
            value: option,
            child: Text(option),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedClazz = value;
        });
      },
    );
  }

  Widget _buildSearchButton() {
    return ElevatedButton.icon(
      onPressed: _onSearch,
      icon: const Icon(Icons.search),
      label: const Text('検索'),
    );
  }
}

/// 検索結果リストウィジェット
///
/// Requirements: 4.11, 4.12
class _MetaSearchResultList extends ConsumerWidget {
  /// 検索が1度でも実行されたかどうか
  final bool hasSearched;

  /// アイテムタップ時のコールバック
  final void Function(MetaSearchResultItem item) onTapItem;

  const _MetaSearchResultList({
    required this.hasSearched,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(metaSearchResultProvider);

    // 未検索状態
    if (!hasSearched) {
      return Center(
        child: Text(
          '検索条件を入力して「検索」ボタンを押してください',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
    }

    // 検索結果が0件の場合（Requirements: 4.10）
    if (results.isEmpty) {
      return Center(
        child: Text(
          '見つかりませんでした',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
    }

    // 検索結果リスト（Requirements: 4.11, 4.12）
    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = results[index];
        return MetaSearchResultTile(
          item: item,
          onTap: () => onTapItem(item),
        );
      },
    );
  }
}
