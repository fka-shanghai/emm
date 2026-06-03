import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/input_bindings.dart';

/// 入力バインディング設定を管理する Notifier
///
/// - 起動時に shared_preferences からロードする（キー: `emm_input_bindings`）
/// - 保存データがない場合は [InputBindings.defaults()] を使用する
/// - 破損データはデフォルト設定にフォールバックする
/// - 将来の設定UI実装時は [update] メソッドを呼び出して保存する
class InputBindingsNotifier extends AsyncNotifier<InputBindings> {
  static const _prefsKey = 'emm_input_bindings';

  @override
  Future<InputBindings> build() async {
    return _load();
  }

  Future<InputBindings> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_prefsKey);
      if (jsonStr == null) return InputBindings.defaults();

      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      return InputBindings.fromJson(json);
    } catch (e) {
      // 破損データはデフォルトにフォールバック
      return InputBindings.defaults();
    }
  }

  /// バインディング設定を更新して永続化する
  ///
  /// 将来の設定UI実装時に呼び出す。
  Future<void> save(InputBindings bindings) async {
    state = AsyncData(bindings);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(bindings.toJson()));
    } catch (_) {
      // 保存失敗はサイレントに無視（次回起動時にデフォルトに戻るだけ）
    }
  }

  /// デフォルト設定にリセットして永続化する
  Future<void> resetToDefaults() async {
    await save(InputBindings.defaults());
  }
}

/// 入力バインディング設定を管理する AsyncNotifierProvider
final inputBindingsProvider =
    AsyncNotifierProvider<InputBindingsNotifier, InputBindings>(
  InputBindingsNotifier.new,
);
