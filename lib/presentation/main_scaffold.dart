import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/input_bindings.dart';
import '../viewmodels/providers.dart';
import 'book_list/book_list_panel.dart';
import 'drop_zone.dart';
import 'keyboard/keyboard_shortcuts.dart';
import 'layout/three_pane_layout.dart';
import 'menubar/custom_title_bar.dart';
import 'status_bar/status_bar.dart';
import 'toc/toc_panel.dart';
import 'viewer/image_viewer_panel.dart';

/// アプリ最上位のスキャフォールド
///
/// - `DropZone` でウィンドウ全体をラップし、ドラッグ＆ドロップを受け付ける
/// - `ThreePaneLayout` を内包し、3ペインレイアウトを提供する
/// - 起動時の状態復元結果（パス不存在ブック除去・データ破損）をスナックバーで通知する
/// - [inputBindingsProvider] からキーバインディングを読み込み、
///   [Shortcuts] ウィジェットのマップを動的に生成する
///
/// ドロップ処理の詳細は `DropZone` ウィジェットに委譲する。
///
/// Requirements: 4.7, 4.8, 8.1
class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  bool _startupNotificationShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowStartupNotification();
    });
  }

  /// 起動時の状態復元結果を確認し、必要に応じてスナックバーを表示する
  void _checkAndShowStartupNotification() {
    if (_startupNotificationShown) return;

    final asyncState = ref.read(appStateProvider);

    if (asyncState.isLoading) {
      ref.listenManual(appStateProvider, (_, next) {
        if (!next.isLoading && !_startupNotificationShown) {
          _checkAndShowStartupNotification();
        }
      });
      return;
    }

    if (_startupNotificationShown) return;
    _startupNotificationShown = true;

    final notifier = ref.read(appStateProvider.notifier);
    final result = notifier.startupRestoreResult;

    if (!mounted) return;

    if (result.wasCorrupted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('保存データが破損していたため、初期状態で起動しました'),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    if (result.removedBooksResult.hasRemovedBooks) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('存在しないブックがあったため削除しました'),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appStateProvider, (previous, next) {
      if (previous?.isLoading == true && !next.isLoading) {
        _checkAndShowStartupNotification();
      }
    });

    // inputBindingsProvider からキーバインディングを読み込む。
    // ロード中またはエラー時はデフォルト設定を使用する。
    final bindings = ref.watch(inputBindingsProvider).value ??
        InputBindings.defaults();

    // バインディングから Shortcuts ウィジェット用マップを動的に生成する。
    // バインディング設定が変わると自動的に再ビルドされる。
    final shortcutMap = buildShortcutMap(bindings);

    return Scaffold(
      body: Column(
        children: [
          const CustomTitleBar(),
          Expanded(
            child: Shortcuts(
              shortcuts: shortcutMap,
              child: Actions(
                actions: buildActions(ref),
                child: Focus(
                  autofocus: true,
                  // DropZone を Stack の最上位に置き、ThreePaneLayout + StatusBar を含む
                  // ウィンドウ全体をドロップ受付領域として覆う
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          Expanded(
                            child: ThreePaneLayout(
                              leftPane: const TocPanel(),
                              centerPane: const ImageViewerPanel(),
                              rightPane: const BookListPanel(),
                            ),
                          ),
                          const StatusBar(),
                        ],
                      ),
                      const Positioned.fill(
                        child: DropZone(
                          child: SizedBox.expand(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
