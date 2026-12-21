part of 'catalog_bloc.dart';

enum CatalogStatus { initial, loading, loadingMore, success, failure }

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.items = const [],
    this.categories = const [],
    this.query = '',
    this.category,
    this.sort = ProductSort.newest,
    this.page = 1,
    this.hasMore = true,
    this.total = 0,
    this.error,
  });

  final CatalogStatus status;
  final List<Product> items;
  final List<String> categories;
  final String query;
  final String? category;
  final ProductSort sort;
  final int page;
  final bool hasMore;
  final int total;
  final String? error;

  CatalogState copyWith({
    CatalogStatus? status,
    List<Product>? items,
    List<String>? categories,
    String? query,
    String? category,
    bool clearCategory = false,
    ProductSort? sort,
    int? page,
    bool? hasMore,
    int? total,
    String? error,
  }) {
    return CatalogState(
      status: status ?? this.status,
      items: items ?? this.items,
      categories: categories ?? this.categories,
      query: query ?? this.query,
      category: clearCategory ? null : (category ?? this.category),
      sort: sort ?? this.sort,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    categories,
    query,
    category,
    sort,
    page,
    hasMore,
    total,
    error,
  ];
}
