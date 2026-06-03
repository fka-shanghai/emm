import 'package:flutter/services.dart';
//
// キーボード・マウスどちらのトリガーにも対応する。
// 将来的に設定UIでこの enum の値を一覧表示し、各トリガーを割り当てる。
// ─────────────────────────────────────────────────────────────────────────────

enum AppCommand {
  /// 次のページへ移動
  nextPage,

  /// 前のページへ移動
  prevPage,

  /// 現在ページを目次に追加
  addTocEntry,

  /// フィット/実寸トグル
  toggleFitMode,

  /// ズームイン
  zoomIn,

  /// ズームアウト
  zoomOut,

  /// 最初のページへジャンプ
  jumpToFirst,

  /// 最後のページへジャンプ
  jumpToLast,

  /// ページ番号入力ダイアログを表示してジャンプ
  jumpToPage,

  /// フィットモードに切り替え（Cキー）
  setDisplaySizeFit,

  /// 原寸モードに切り替え（Xキー）
  setDisplaySizeActualSize,

  /// 縦横フィットモードに切り替え（Vキー）
  setDisplaySizeDimensionFit,

  /// 指定サイズ入力ダイアログを表示（Bキー）
  setDisplaySizeCustom,
}

// ─────────────────────────────────────────────────────────────────────────────
// KeyBinding: 1つのキーボードトリガー
// ─────────────────────────────────────────────────────────────────────────────

/// キーボードショートカットの1エントリ
class KeyBinding {
  final LogicalKeyboardKey key;
  final bool ctrl;
  final bool shift;
  final bool alt;

  const KeyBinding({
    required this.key,
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
  });

  /// Flutter の [SingleActivator] に変換する
  // toActivator() は presentation 層の KeyBindingExtension で定義する

  /// JSON シリアライズ
  Map<String, dynamic> toJson() => {
        'keyId': key.keyId,
        'ctrl': ctrl,
        'shift': shift,
        'alt': alt,
      };

  /// JSON デシリアライズ
  factory KeyBinding.fromJson(Map<String, dynamic> json) => KeyBinding(
        key: LogicalKeyboardKey(json['keyId'] as int),
        ctrl: json['ctrl'] as bool? ?? false,
        shift: json['shift'] as bool? ?? false,
        alt: json['alt'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      other is KeyBinding &&
      key == other.key &&
      ctrl == other.ctrl &&
      shift == other.shift &&
      alt == other.alt;

  @override
  int get hashCode => Object.hash(key, ctrl, shift, alt);
}

// ─────────────────────────────────────────────────────────────────────────────
// MouseWheelAction: マウスホイール操作の種類
// ─────────────────────────────────────────────────────────────────────────────

enum MouseWheelDirection {
  /// ホイールを下（手前）に回す
  down,

  /// ホイールを上（奥）に回す
  up,
}

/// マウスホイールトリガーの1エントリ
class MouseWheelBinding {
  final MouseWheelDirection direction;
  final bool ctrl;
  final bool shift;
  final bool alt;

  const MouseWheelBinding({
    required this.direction,
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
  });

  Map<String, dynamic> toJson() => {
        'direction': direction.name,
        'ctrl': ctrl,
        'shift': shift,
        'alt': alt,
      };

  factory MouseWheelBinding.fromJson(Map<String, dynamic> json) =>
      MouseWheelBinding(
        direction: MouseWheelDirection.values.byName(
          json['direction'] as String,
        ),
        ctrl: json['ctrl'] as bool? ?? false,
        shift: json['shift'] as bool? ?? false,
        alt: json['alt'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      other is MouseWheelBinding &&
      direction == other.direction &&
      ctrl == other.ctrl &&
      shift == other.shift &&
      alt == other.alt;

  @override
  int get hashCode => Object.hash(direction, ctrl, shift, alt);
}

// ─────────────────────────────────────────────────────────────────────────────
// MouseClickArea: クリック位置の区分
// ─────────────────────────────────────────────────────────────────────────────

enum MouseClickArea {
  /// 画像の水平方向50%より右側
  rightHalf,

  /// 画像の水平方向50%より左側
  leftHalf,
}

/// マウスクリックトリガーの1エントリ
class MouseClickBinding {
  final MouseClickArea area;
  final bool doubleClick;
  final bool ctrl;
  final bool shift;
  final bool alt;

  const MouseClickBinding({
    required this.area,
    this.doubleClick = false,
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
  });

  Map<String, dynamic> toJson() => {
        'area': area.name,
        'doubleClick': doubleClick,
        'ctrl': ctrl,
        'shift': shift,
        'alt': alt,
      };

  factory MouseClickBinding.fromJson(Map<String, dynamic> json) =>
      MouseClickBinding(
        area: MouseClickArea.values.byName(json['area'] as String),
        doubleClick: json['doubleClick'] as bool? ?? false,
        ctrl: json['ctrl'] as bool? ?? false,
        shift: json['shift'] as bool? ?? false,
        alt: json['alt'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      other is MouseClickBinding &&
      area == other.area &&
      doubleClick == other.doubleClick &&
      ctrl == other.ctrl &&
      shift == other.shift &&
      alt == other.alt;

  @override
  int get hashCode => Object.hash(area, doubleClick, ctrl, shift, alt);
}

// ─────────────────────────────────────────────────────────────────────────────
// InputBindings: 全バインディングを保持するモデル
// ─────────────────────────────────────────────────────────────────────────────

/// アプリ全体の入力バインディング設定
///
/// - [keyBindings]: コマンドに対するキーボードトリガーのリスト（1コマンドに複数キー可）
/// - [wheelBindings]: コマンドに対するマウスホイールトリガーのリスト
/// - [clickBindings]: コマンドに対するマウスクリックトリガーのリスト
///
/// デフォルト値は [InputBindings.defaults()] で取得できる。
/// JSON シリアライズ/デシリアライズに対応しており、将来の永続化に備える。
class InputBindings {
  final Map<AppCommand, List<KeyBinding>> keyBindings;
  final Map<AppCommand, List<MouseWheelBinding>> wheelBindings;
  final Map<AppCommand, List<MouseClickBinding>> clickBindings;

  const InputBindings({
    required this.keyBindings,
    required this.wheelBindings,
    required this.clickBindings,
  });

  /// デフォルトのバインディング設定
  factory InputBindings.defaults() => InputBindings(
        keyBindings: {
          AppCommand.nextPage: [
            const KeyBinding(key: LogicalKeyboardKey.arrowRight),
            const KeyBinding(key: LogicalKeyboardKey.pageDown),
          ],
          AppCommand.prevPage: [
            const KeyBinding(key: LogicalKeyboardKey.arrowLeft),
            const KeyBinding(key: LogicalKeyboardKey.pageUp),
          ],
          AppCommand.addTocEntry: [
            const KeyBinding(key: LogicalKeyboardKey.keyF),
          ],
          AppCommand.zoomIn: [
            const KeyBinding(key: LogicalKeyboardKey.equal, ctrl: true),
          ],
          AppCommand.zoomOut: [
            const KeyBinding(key: LogicalKeyboardKey.minus, ctrl: true),
          ],
          AppCommand.toggleFitMode: [],
          AppCommand.jumpToFirst: [
            const KeyBinding(key: LogicalKeyboardKey.digit0),
          ],
          AppCommand.jumpToLast: [
            const KeyBinding(key: LogicalKeyboardKey.digit9),
          ],
          AppCommand.jumpToPage: [
            const KeyBinding(key: LogicalKeyboardKey.keyJ, ctrl: true),
          ],
          AppCommand.setDisplaySizeFit: [
            const KeyBinding(key: LogicalKeyboardKey.keyC),
          ],
          AppCommand.setDisplaySizeActualSize: [
            const KeyBinding(key: LogicalKeyboardKey.keyX),
          ],
          AppCommand.setDisplaySizeDimensionFit: [
            const KeyBinding(key: LogicalKeyboardKey.keyV),
          ],
          AppCommand.setDisplaySizeCustom: [
            const KeyBinding(key: LogicalKeyboardKey.keyB),
          ],
        },
        wheelBindings: {
          AppCommand.nextPage: [
            const MouseWheelBinding(direction: MouseWheelDirection.down),
          ],
          AppCommand.prevPage: [
            const MouseWheelBinding(direction: MouseWheelDirection.up),
          ],
          AppCommand.zoomIn: [
            const MouseWheelBinding(
              direction: MouseWheelDirection.up,
              ctrl: true,
            ),
          ],
          AppCommand.zoomOut: [
            const MouseWheelBinding(
              direction: MouseWheelDirection.down,
              ctrl: true,
            ),
          ],
        },
        clickBindings: {
          AppCommand.nextPage: [
            const MouseClickBinding(area: MouseClickArea.rightHalf),
          ],
          AppCommand.prevPage: [
            const MouseClickBinding(area: MouseClickArea.leftHalf),
          ],
          AppCommand.toggleFitMode: [
            const MouseClickBinding(
              area: MouseClickArea.rightHalf,
              doubleClick: true,
            ),
            const MouseClickBinding(
              area: MouseClickArea.leftHalf,
              doubleClick: true,
            ),
          ],
        },
      );

  // ─── ルックアップヘルパー ───────────────────────────────────────────────────

  /// ホイールイベントに対応する [AppCommand] を返す。
  /// 一致するバインディングがなければ null を返す。
  AppCommand? resolveWheel({
    required MouseWheelDirection direction,
    required bool ctrl,
    required bool shift,
    required bool alt,
  }) {
    for (final entry in wheelBindings.entries) {
      for (final binding in entry.value) {
        if (binding.direction == direction &&
            binding.ctrl == ctrl &&
            binding.shift == shift &&
            binding.alt == alt) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// クリックイベントに対応する [AppCommand] を返す。
  /// 一致するバインディングがなければ null を返す。
  AppCommand? resolveClick({
    required MouseClickArea area,
    required bool doubleClick,
    required bool ctrl,
    required bool shift,
    required bool alt,
  }) {
    for (final entry in clickBindings.entries) {
      for (final binding in entry.value) {
        if (binding.area == area &&
            binding.doubleClick == doubleClick &&
            binding.ctrl == ctrl &&
            binding.shift == shift &&
            binding.alt == alt) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// 指定コマンドのキーバインディング一覧を返す
  ///
  /// presentation 層で [SingleActivator] への変換に使用する。
  List<KeyBinding> bindingsFor(AppCommand command) =>
      keyBindings[command] ?? const [];

  // ─── JSON シリアライズ ──────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'keyBindings': keyBindings.map(
          (cmd, bindings) => MapEntry(
            cmd.name,
            bindings.map((b) => b.toJson()).toList(),
          ),
        ),
        'wheelBindings': wheelBindings.map(
          (cmd, bindings) => MapEntry(
            cmd.name,
            bindings.map((b) => b.toJson()).toList(),
          ),
        ),
        'clickBindings': clickBindings.map(
          (cmd, bindings) => MapEntry(
            cmd.name,
            bindings.map((b) => b.toJson()).toList(),
          ),
        ),
      };

  factory InputBindings.fromJson(Map<String, dynamic> json) {
    Map<AppCommand, List<T>> parseMap<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      if (raw is! Map) return {};
      return Map.fromEntries(
        raw.entries.map((e) {
          final cmd = AppCommand.values.where((c) => c.name == e.key).firstOrNull;
          if (cmd == null) return null;
          final list = (e.value as List)
              .map((item) => fromJson(item as Map<String, dynamic>))
              .toList();
          return MapEntry(cmd, list);
        }).whereType<MapEntry<AppCommand, List<T>>>(),
      );
    }

    final defaults = InputBindings.defaults();
    return InputBindings(
      keyBindings: {
        ...defaults.keyBindings,
        ...parseMap(json['keyBindings'], KeyBinding.fromJson),
      },
      wheelBindings: {
        ...defaults.wheelBindings,
        ...parseMap(json['wheelBindings'], MouseWheelBinding.fromJson),
      },
      clickBindings: {
        ...defaults.clickBindings,
        ...parseMap(json['clickBindings'], MouseClickBinding.fromJson),
      },
    );
  }

  InputBindings copyWith({
    Map<AppCommand, List<KeyBinding>>? keyBindings,
    Map<AppCommand, List<MouseWheelBinding>>? wheelBindings,
    Map<AppCommand, List<MouseClickBinding>>? clickBindings,
  }) =>
      InputBindings(
        keyBindings: keyBindings ?? this.keyBindings,
        wheelBindings: wheelBindings ?? this.wheelBindings,
        clickBindings: clickBindings ?? this.clickBindings,
      );
}
