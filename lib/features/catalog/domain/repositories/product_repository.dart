import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';

abstract class ProductRepository {
  Future<Result<ProductPage>> getProductsPage({
    required int page,
    String query = '',
    String? category,
    ProductSort sort = ProductSort.newest,
  });

  Future<Result<Product>> getProduct(int id);

  Future<Result<List<String>>> getCategories();

  Future<Result<List<Product>>> getRelated(int productId);

  List<ProductReview> reviewsFor(Product product);
}
