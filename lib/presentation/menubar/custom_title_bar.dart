import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../book_meta/meta_search_panel.dart';
import 'menubar_book_info.dart';

/// カスタムタイトルバーウィジェット
///
/// OSネイティブのタイトルバーを非表示にして Flutter 側で実装するタイトルバー。
/// DragToMoveArea でラップしてドラッグによるウィンドウ移動を可能にする。
///
/// レイアウト:
///   左: アプリアイコン（assets/icons/emm_icon.png）+ 「emm」テキスト
///   中央: MenuBarBookInfo ウィジェット（既存）
///   右: MetaSearchButton + 最小化・最大化・閉じるボタン（window_manager API 使用）
///
/// Requirements: 4.1, 5.2, 5.3, 5.4, 5.5
class CustomTitleBar extends StatelessWidget {
  const CustomTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    return DragToMoveArea(
      child: SizedBox(
        height: 36.0,
        child: Row(
          children: [
            // 左側: アプリアイコン + アプリ名
            const SizedBox(width: 8),
            Image.asset(
              'assets/icons/emm_icon.png',
              width: 18,
              height: 18,
            ),
            const SizedBox(width: 6),
            const Text(
              'EMM',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            // 中央: ブック情報（Expanded で残りスペースを占有）
            const Expanded(
              child: MenuBarBookInfo(),
            ),
            // MetaSearchButton: メタ情報横断検索パネルを開く（Requirements: 4.1）
            const MetaSearchButton(),
            // 右側: ウィンドウ操作ボタン
            _WindowControlButtons(),
          ],
        ),
      ),
    );
  }
}

/// ウィンドウ操作ボタン（最小化・最大化・閉じる）
class _WindowControlButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 最小化ボタン
        _TitleBarButton(
          icon: Icons.remove,
          tooltip: '最小化',
          onPressed: () => windowManager.minimize(),
        ),
        // 最大化/復元ボタン
        _MaximizeButton(),
        // 閉じるボタン
        _TitleBarButton(
          icon: Icons.close,
          tooltip: '閉じる',
          onPressed: () => windowManager.close(),
          isCloseButton: true,
        ),
      ],
    );
  }
}

/// 最大化/復元ボタン（状態に応じてアイコンを切り替える）
class _MaximizeButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _TitleBarButton(
      icon: Icons.crop_square,
      tooltip: '最大化',
      onPressed: () async {
        final isMaximized = await windowManager.isMaximized();
        if (isMaximized) {
          await windowManager.unmaximize();
        } else {
          await windowManager.maximize();
        }
      },
    );
  }
}

/// タイトルバー用の汎用ボタン
class _TitleBarButton extends StatelessWidget {
  const _TitleBarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isCloseButton = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isCloseButton;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        hoverColor: isCloseButton
            ? Colors.red.withValues(alpha: 0.8)
            : Theme.of(context).hoverColor,
        child: SizedBox(
          width: 46,
          height: 36,
          child: Icon(icon, size: 16),
        ),
      ),
    );
  }
}
