import 'package:flutter/foundation.dart';

/// メタ情報横断検索のクエリ
@immutable
class MetaSearchQuery {
  final String author; // 空文字列 = 条件なし
  final String tags; // 空文字列 = 条件なし
  final String issue; // 空文字列 = 条件なし
  final String clazz; // 空文字列 = 条件なし（Dart 予約語 class を避けるため clazz）
  final String series; // 空文字列 = 条件なし

  const MetaSearchQuery({
    this.author = '',
    this.tags = '',
    this.issue = '',
    this.clazz = '',
    this.series = '',
  });

  bool get isEmpty =>
      author.isEmpty &&
      tags.isEmpty &&
      issue.isEmpty &&
      clazz.isEmpty &&
      series.isEmpty;
}
