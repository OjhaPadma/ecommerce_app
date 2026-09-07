import 'package:ecommerce_app/core/error/exceptions.dart';
import 'package:ecommerce_app/core/storage/hive_boxes.dart';
import 'package:ecommerce_app/features/catalog/data/models/product_model.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:hive/hive.dart';

class ProductLocalDataSource {
  ProductLocalDataSource({Box<dynamic>? box})
    : _box = box ?? Hive.box<dynamic>(HiveBoxes.products);

  final Box<dynamic> _box;

  Future<void> cacheProducts(List<Product> products) async {
    await _box.put(
      'all',
      products.map(ProductModel.toJson).toList(),
    );
    await _box.put('fetchedAt', DateTime.now().toIso8601String());
  }

  List<Product> readProducts() {
    final raw = _box.get('all');
    if (raw is! List) throw const CacheException('No cached products');
    return raw
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  List<Product> readProductsOrEmpty() {
    try {
      return readProducts();
    } on CacheException {
      return const [];
    }
  }
}
