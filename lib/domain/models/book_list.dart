import 'package:flutter/foundation.dart';

import 'book.dart';

/// 名前付きブックのコレクション
@immutable
class BookList {
  final String id;
  final String name;
  final List<Book> books;

  const BookList({
    required this.id,
    required this.name,
    required this.books,
  });

  BookList copyWith({
    String? id,
    String? name,
    List<Book>? books,
  }) {
    return BookList(
      id: id ?? this.id,
      name: name ?? this.name,
      books: books ?? this.books,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'books': books.map((b) => b.toJson()).toList(),
      };

  factory BookList.fromJson(Map<String, dynamic> json) => BookList(
        id: json['id'] as String,
        name: json['name'] as String,
        books: (json['books'] as List<dynamic>)
            .map((b) => Book.fromJson(b as Map<String, dynamic>))
            .toList(),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookList &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          listEquals(books, other.books);

  @override
  int get hashCode => id.hashCode ^ name.hashCode ^ Object.hashAll(books);
}
