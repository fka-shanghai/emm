import 'package:flutter/foundation.dart';

import 'book_list.dart';
import 'book_meta.dart';
import 'toc_entry.dart';

/// ペイン幅の設定
@immutable
class PaneWidths {
  final double leftPaneWidth;
  final double rightPaneWidth;

  const PaneWidths({
    this.leftPaneWidth = 200.0,
    this.rightPaneWidth = 220.0,
  });

  PaneWidths copyWith({
    double? leftPaneWidth,
    double? rightPaneWidth,
  }) {
    return PaneWidths(
      leftPaneWidth: leftPaneWidth ?? this.leftPaneWidth,
      rightPaneWidth: rightPaneWidth ?? this.rightPaneWidth,
    );
  }

  Map<String, dynamic> toJson() => {
        'leftPaneWidth': leftPaneWidth,
        'rightPaneWidth': rightPaneWidth,
      };

  factory PaneWidths.fromJson(Map<String, dynamic> json) => PaneWidths(
        leftPaneWidth: (json['leftPaneWidth'] as num).toDouble(),
        rightPaneWidth: (json['rightPaneWidth'] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaneWidths &&
          runtimeType == other.runtimeType &&
          leftPaneWidth == other.leftPaneWidth &&
          rightPaneWidth == other.rightPaneWidth;

  @override
  int get hashCode => leftPaneWidth.hashCode ^ rightPaneWidth.hashCode;
}

/// アプリ全体の永続化状態
@immutable
class AppState {
  final List<BookList> bookLists;
  final String activeBookListId;
  final Map<String, List<TocEntry>> tocMap;
  final Map<String, BookMeta> bookMetaMap; // bookId → BookMeta
  final PaneWidths paneWidths;

  const AppState({
    required this.bookLists,
    required this.activeBookListId,
    required this.tocMap,
    this.bookMetaMap = const {}, // デフォルト空マップ（後方互換）
    required this.paneWidths,
  });

  AppState copyWith({
    List<BookList>? bookLists,
    String? activeBookListId,
    Map<String, List<TocEntry>>? tocMap,
    Map<String, BookMeta>? bookMetaMap,
    PaneWidths? paneWidths,
  }) {
    return AppState(
      bookLists: bookLists ?? this.bookLists,
      activeBookListId: activeBookListId ?? this.activeBookListId,
      tocMap: tocMap ?? this.tocMap,
      bookMetaMap: bookMetaMap ?? this.bookMetaMap,
      paneWidths: paneWidths ?? this.paneWidths,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'activeBookListId': activeBookListId,
        'bookLists': bookLists.map((bl) => bl.toJson()).toList(),
        'tocMap': tocMap.map(
          (key, value) => MapEntry(
            key,
            value.map((e) => e.toJson()).toList(),
          ),
        ),
        'bookMetaMap': bookMetaMap.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
        'paneWidths': paneWidths.toJson(),
      };

  factory AppState.fromJson(Map<String, dynamic> json) => AppState(
        activeBookListId: json['activeBookListId'] as String,
        bookLists: (json['bookLists'] as List<dynamic>)
            .map((bl) => BookList.fromJson(bl as Map<String, dynamic>))
            .toList(),
        tocMap: (json['tocMap'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(
            key,
            (value as List<dynamic>)
                .map((e) => TocEntry.fromJson(e as Map<String, dynamic>))
                .toList(),
          ),
        ),
        bookMetaMap:
            ((json['bookMetaMap'] as Map<String, dynamic>?) ?? {}).map(
          (key, value) => MapEntry(
            key,
            BookMeta.fromJson(value as Map<String, dynamic>),
          ),
        ),
        paneWidths: PaneWidths.fromJson(
          json['paneWidths'] as Map<String, dynamic>,
        ),
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AppState) return false;
    if (runtimeType != other.runtimeType) return false;
    if (!listEquals(bookLists, other.bookLists)) return false;
    if (activeBookListId != other.activeBookListId) return false;
    if (paneWidths != other.paneWidths) return false;
    // mapEquals uses == on values, which is identity-based for List.
    // We need deep equality for List<TocEntry> values.
    if (tocMap.length != other.tocMap.length) return false;
    for (final key in tocMap.keys) {
      if (!other.tocMap.containsKey(key)) return false;
      if (!listEquals(tocMap[key], other.tocMap[key])) return false;
    }
    // bookMetaMap の深い等価比較
    if (bookMetaMap.length != other.bookMetaMap.length) return false;
    for (final key in bookMetaMap.keys) {
      if (!other.bookMetaMap.containsKey(key)) return false;
      if (bookMetaMap[key] != other.bookMetaMap[key]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hashAll(bookLists) ^
      activeBookListId.hashCode ^
      Object.hashAll(tocMap.entries) ^
      Object.hashAll(bookMetaMap.entries) ^
      paneWidths.hashCode;
}
