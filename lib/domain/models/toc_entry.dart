import 'package:flutter/foundation.dart';

/// 目次エントリ（ブック内のブックマーク）
@immutable
class TocEntry {
  final String id;
  final int pageIndex;
  final String title;

  const TocEntry({
    required this.id,
    required this.pageIndex,
    required this.title,
  });

  TocEntry copyWith({
    String? id,
    int? pageIndex,
    String? title,
  }) {
    return TocEntry(
      id: id ?? this.id,
      pageIndex: pageIndex ?? this.pageIndex,
      title: title ?? this.title,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'pageIndex': pageIndex,
        'title': title,
      };

  factory TocEntry.fromJson(Map<String, dynamic> json) => TocEntry(
        id: json['id'] as String,
        pageIndex: json['pageIndex'] as int,
        title: json['title'] as String,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TocEntry &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          pageIndex == other.pageIndex &&
          title == other.title;

  @override
  int get hashCode => id.hashCode ^ pageIndex.hashCode ^ title.hashCode;
}
