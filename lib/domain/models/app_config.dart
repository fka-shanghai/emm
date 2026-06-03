import 'package:flutter/foundation.dart';

import 'app_state.dart';

/// アプリのグローバル設定（app_config.json に対応）
@immutable
class AppConfig {
  final String activeBookListId;
  final PaneWidths paneWidths;
  final List<String> bookClassOptions; // class フィールドの有効値リスト

  static const List<String> defaultBookClassOptions = [
    'comic-book',
    'magazine',
    'cg-collection',
  ];

  const AppConfig({
    required this.activeBookListId,
    required this.paneWidths,
    this.bookClassOptions = defaultBookClassOptions,
  });

  AppConfig copyWith({
    String? activeBookListId,
    PaneWidths? paneWidths,
    List<String>? bookClassOptions,
  }) {
    return AppConfig(
      activeBookListId: activeBookListId ?? this.activeBookListId,
      paneWidths: paneWidths ?? this.paneWidths,
      bookClassOptions: bookClassOptions ?? this.bookClassOptions,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppConfig &&
          runtimeType == other.runtimeType &&
          activeBookListId == other.activeBookListId &&
          paneWidths == other.paneWidths &&
          listEquals(bookClassOptions, other.bookClassOptions);

  @override
  int get hashCode =>
      activeBookListId.hashCode ^
      paneWidths.hashCode ^
      Object.hashAll(bookClassOptions);
}
