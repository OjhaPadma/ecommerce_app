import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Display name for a FakeStoreAPI category, which arrives lower case with "jewelry" misspelled.
String categoryLabel(String category) => category == 'jewelery'
    ? 'Jewelry'
    : toBeginningOfSentenceCase(category);

class Product extends Equatable {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    required this.rating,
    required this.ratingCount,
  });

  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String image;
  final double rating;
  final int ratingCount;

  List<String> get gallery => [image, image, image];

  @override
  List<Object?> get props => [
    id,
    title,
    price,
    description,
    category,
    image,
    rating,
    ratingCount,
  ];
}

enum ProductSort { priceLow, priceHigh, rating, newest }

class ProductPage extends Equatable {
  const ProductPage({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.total,
  });

  final List<Product> items;
  final int page;
  final bool hasMore;
  final int total;

  @override
  List<Object?> get props => [items, page, hasMore, total];
}

class ProductReview extends Equatable {
  const ProductReview({
    required this.author,
    required this.rating,
    required this.body,
  });

  final String author;
  final double rating;
  final String body;

  @override
  List<Object?> get props => [author, rating, body];
}
