import 'package:flutter/foundation.dart';

/// ブックに付属するメタ情報
@immutable
class BookMeta {
  final String author; // 最大255文字、未設定時は ""
  final String tags; // 最大1000文字のカンマ区切り、未設定時は ""
  final String issue; // 最大255文字、未設定時は ""
  final String clazz; // 未設定時は ""（Dart 予約語 class を避けるため clazz）
  final String series; // 最大255文字、未設定時は ""

  const BookMeta({
    this.author = '',
    this.tags = '',
    this.issue = '',
    this.clazz = '',
    this.series = '',
  });

  /// 全フィールドが未設定かどうか
  bool get isEmpty =>
      author.isEmpty &&
      tags.isEmpty &&
      issue.isEmpty &&
      clazz.isEmpty &&
      series.isEmpty;

  BookMeta copyWith({
    String? author,
    String? tags,
    String? issue,
    String? clazz,
    String? series,
  }) {
    return BookMeta(
      author: author ?? this.author,
      tags: tags ?? this.tags,
      issue: issue ?? this.issue,
      clazz: clazz ?? this.clazz,
      series: series ?? this.series,
    );
  }

  Map<String, dynamic> toJson() => {
        'author': author,
        'tags': tags,
        'issue': issue,
        'class': clazz, // JSON キーは 'class'
        'series': series,
      };

  factory BookMeta.fromJson(Map<String, dynamic> json) => BookMeta(
        author: (json['author'] as String?) ?? '',
        tags: (json['tags'] as String?) ?? '',
        issue: (json['issue'] as String?) ?? '',
        clazz: (json['class'] as String?) ?? '',
        series: (json['series'] as String?) ?? '',
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookMeta &&
          runtimeType == other.runtimeType &&
          author == other.author &&
          tags == other.tags &&
          issue == other.issue &&
          clazz == other.clazz &&
          series == other.series;

  @override
  int get hashCode =>
      author.hashCode ^
      tags.hashCode ^
      issue.hashCode ^
      clazz.hashCode ^
      series.hashCode;
}
