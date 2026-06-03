/// アプリケーションのエントリポイント。
///
/// Flutterバインディングの初期化、ウィンドウマネージャーの設定（タイトルバー非表示）を行い、
/// Riverpod の ProviderScope でラップして [EmmApp] を起動する。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';

/// アプリ起動エントリポイント。
///
/// ウィンドウオプション（タイトルバー非表示）を設定してからアプリを起動する。
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    titleBarStyle: TitleBarStyle.hidden,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(
    const ProviderScope(
      child: EmmApp(),
    ),
  );
}
