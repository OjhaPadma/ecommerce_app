part of 'catalog_bloc.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => [];
}

class CatalogStarted extends CatalogEvent {
  const CatalogStarted();
}

class CatalogQueryChanged extends CatalogEvent {
  const CatalogQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class CatalogCategorySelected extends CatalogEvent {
  const CatalogCategorySelected(this.category);

  final String? category;

  @override
  List<Object?> get props => [category];
}

class CatalogSortChanged extends CatalogEvent {
  const CatalogSortChanged(this.sort);

  final ProductSort sort;

  @override
  List<Object?> get props => [sort];
}

class CatalogLoadMore extends CatalogEvent {
  const CatalogLoadMore();
}

class CatalogRefreshed extends CatalogEvent {
  const CatalogRefreshed();
}
