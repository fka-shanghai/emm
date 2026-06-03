import 'package:flutter/foundation.dart';

/// ブックの種類
enum BookType { folder, zip }

/// ブック（フォルダまたはZIPファイルの1単位）
@immutable
class Book {
  final String id;
  final String path;
  final BookType type;
  final String displayName;
  final DateTime addedAt;

  const Book({
    required this.id,
    required this.path,
    required this.type,
    required this.displayName,
    required this.addedAt,
  });

  Book copyWith({
    String? id,
    String? path,
    BookType? type,
    String? displayName,
    DateTime? addedAt,
  }) {
    return Book(
      id: id ?? this.id,
      path: path ?? this.path,
      type: type ?? this.type,
      displayName: displayName ?? this.displayName,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'type': type.name,
        'displayName': displayName,
        'addedAt': addedAt.toIso8601String(),
      };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'] as String,
        path: json['path'] as String,
        type: BookType.values.byName(json['type'] as String),
        displayName: json['displayName'] as String,
        addedAt: DateTime.parse(json['addedAt'] as String),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          path == other.path &&
          type == other.type &&
          displayName == other.displayName &&
          addedAt == other.addedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      path.hashCode ^
      type.hashCode ^
      displayName.hashCode ^
      addedAt.hashCode;
}
