import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';

class ProductModel {
  static Product fromJson(Map<String, dynamic> json) {
    final rating = json['rating'];
    return Product(
      id: json['id'] as int,
      title: json['title'] as String,
      price: (json['price'] as num).toDouble(),
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      image: json['image'] as String? ?? '',
      rating: rating is Map
          ? (rating['rate'] as num).toDouble()
          : (json['rating'] as num?)?.toDouble() ?? 0,
      ratingCount: rating is Map
          ? (rating['count'] as num).toInt()
          : (json['ratingCount'] as num?)?.toInt() ?? 0,
    );
  }

  static Map<String, dynamic> toJson(Product product) => {
    'id': product.id,
    'title': product.title,
    'price': product.price,
    'description': product.description,
    'category': product.category,
    'image': product.image,
    'rating': {'rate': product.rating, 'count': product.ratingCount},
  };
}
