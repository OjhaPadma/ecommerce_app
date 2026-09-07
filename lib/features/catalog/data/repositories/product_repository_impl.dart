import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/network/failure_mapper.dart';
import 'package:ecommerce_app/core/network/network_info.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/catalog/data/datasources/product_local_data_source.dart';
import 'package:ecommerce_app/features/catalog/data/datasources/product_remote_data_source.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/repositories/product_repository.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl({
    required ProductRemoteDataSource remote,
    required ProductLocalDataSource local,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _local = local,
       _networkInfo = networkInfo;

  final ProductRemoteDataSource _remote;
  final ProductLocalDataSource _local;
  final NetworkInfo _networkInfo;

  List<Product> _memory = [];

  @override
  Future<Result<ProductPage>> getProductsPage({
    required int page,
    String query = '',
    String? category,
    ProductSort sort = ProductSort.newest,
  }) async {
    final catalog = await _loadCatalog();
    return catalog.fold(FailureResult.new, (products) {
      var filtered = products;
      final needle = query.trim().toLowerCase();
      if (needle.isNotEmpty) {
        filtered = filtered
            .where(
              (product) =>
                  product.title.toLowerCase().contains(needle) ||
                  product.description.toLowerCase().contains(needle) ||
                  product.category.toLowerCase().contains(needle),
            )
            .toList();
      }
      if (category != null && category.isNotEmpty) {
        filtered = filtered.where((product) => product.category == category).toList();
      }
      filtered = [...filtered]..sort((a, b) {
        switch (sort) {
          case ProductSort.priceLow:
            return a.price.compareTo(b.price);
          case ProductSort.priceHigh:
            return b.price.compareTo(a.price);
          case ProductSort.rating:
            return b.rating.compareTo(a.rating);
          case ProductSort.newest:
            return b.id.compareTo(a.id);
        }
      });
      final start = (page - 1) * AppConfig.pageSize;
      if (start >= filtered.length) {
        return Success(
          ProductPage(items: const [], page: page, hasMore: false, total: filtered.length),
        );
      }
      final end = (start + AppConfig.pageSize).clamp(0, filtered.length);
      final slice = filtered.sublist(start, end);
      return Success(
        ProductPage(
          items: slice,
          page: page,
          hasMore: end < filtered.length,
          total: filtered.length,
        ),
      );
    });
  }

  @override
  Future<Result<Product>> getProduct(int id) async {
    final catalog = await _loadCatalog();
    return catalog.fold(FailureResult.new, (products) {
      try {
        return Success(products.firstWhere((product) => product.id == id));
      } on StateError {
        return const FailureResult(ServerFailure('Product not found'));
      }
    });
  }

  @override
  Future<Result<List<String>>> getCategories() async {
    final catalog = await _loadCatalog();
    return catalog.fold(FailureResult.new, (products) {
      final categories = products.map((product) => product.category).toSet().toList()
        ..sort();
      return Success(categories);
    });
  }

  @override
  Future<Result<List<Product>>> getRelated(int productId) async {
    final catalog = await _loadCatalog();
    return catalog.fold(FailureResult.new, (products) {
      Product? current;
      for (final product in products) {
        if (product.id == productId) current = product;
      }
      if (current == null) return const Success(<Product>[]);
      final related = products
          .where((product) => product.category == current!.category && product.id != productId)
          .take(4)
          .toList();
      return Success(related);
    });
  }

  @override
  List<ProductReview> reviewsFor(Product product) {
    final authors = ['Alex M.', 'Priya S.', 'Jordan K.', 'Samira L.'];
    final bodies = [
      'Exactly as described. Shipping was quick.',
      'Great value for the price. Would buy again.',
      'Solid quality. The photos match the product.',
      'Nice everyday pick. Packaging was careful.',
    ];
    final count = (product.ratingCount % 3) + 2;
    return List.generate(count, (index) {
      return ProductReview(
        author: authors[(product.id + index) % authors.length],
        rating: (product.rating - (index * 0.2)).clamp(3.0, 5.0),
        body: bodies[(product.id + index) % bodies.length],
      );
    });
  }

  Future<Result<List<Product>>> _loadCatalog() async {
    if (_memory.isNotEmpty) return Success(_memory);
    final online = await _networkInfo.isConnected;
    if (online) {
      try {
        final products = await _remote.fetchAll();
        _memory = products;
        await _local.cacheProducts(products);
        return Success(products);
      } catch (error) {
        final cached = _local.readProductsOrEmpty();
        if (cached.isNotEmpty) {
          _memory = cached;
          return Success(cached);
        }
        return FailureResult(mapException(error));
      }
    }
    final cached = _local.readProductsOrEmpty();
    if (cached.isNotEmpty) {
      _memory = cached;
      return Success(cached);
    }
    return const FailureResult(NetworkFailure());
  }
}
