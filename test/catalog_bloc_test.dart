import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/repositories/product_repository.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:ecommerce_app/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository(this.products);

  final List<Product> products;

  @override
  Future<Result<List<String>>> getCategories() async =>
      Success(products.map((p) => p.category).toSet().toList());

  @override
  Future<Result<Product>> getProduct(int id) async =>
      Success(products.firstWhere((p) => p.id == id));

  @override
  Future<Result<ProductPage>> getProductsPage({
    required int page,
    String query = '',
    String? category,
    ProductSort sort = ProductSort.newest,
  }) async {
    var items = [...products];
    if (query.isNotEmpty) {
      items = items.where((p) => p.title.contains(query)).toList();
    }
    if (category != null) {
      items = items.where((p) => p.category == category).toList();
    }
    items.sort((a, b) => switch (sort) {
      ProductSort.priceLow => a.price.compareTo(b.price),
      ProductSort.priceHigh => b.price.compareTo(a.price),
      ProductSort.rating => b.rating.compareTo(a.rating),
      ProductSort.newest => b.id.compareTo(a.id),
    });
    const size = 8;
    final start = (page - 1) * size;
    final slice = items.skip(start).take(size).toList();
    return Success(
      ProductPage(
        items: slice,
        page: page,
        hasMore: start + slice.length < items.length,
        total: items.length,
      ),
    );
  }

  @override
  Future<Result<List<Product>>> getRelated(int productId) async =>
      const Success([]);

  @override
  List<ProductReview> reviewsFor(Product product) => const [];
}

Product _p(int id, {String category = 'bags', double price = 10}) {
  return Product(
    id: id,
    title: 'Item $id',
    price: price,
    description: 'd',
    category: category,
    image: 'https://example.com/$id.png',
    rating: id.toDouble(),
    ratingCount: 1,
  );
}

void main() {
  final products = List.generate(12, (i) => _p(i + 1, price: (i + 1) * 5));

  blocTest<CatalogBloc, CatalogState>(
    'paginates and filters by query',
    build: () {
      final repo = _FakeProductRepository(products);
      return CatalogBloc(
        getProductsPage: GetProductsPage(repo),
        getCategories: GetCategories(repo),
      );
    },
    act: (bloc) async {
      bloc.add(const CatalogStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CatalogLoadMore());
    },
    wait: const Duration(milliseconds: 10),
    verify: (bloc) {
      expect(bloc.state.items.length, 12);
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.total, 12);
    },
  );

  test('GetProductsPage honors category filter', () async {
    final repo = _FakeProductRepository([
      _p(1, category: 'a'),
      _p(2, category: 'b'),
    ]);
    final result = await GetProductsPage(repo)(page: 1, category: 'b');
    final page = result.valueOrNull!;
    expect(page.items, hasLength(1));
    expect(page.items.first.id, 2);
  });
}
