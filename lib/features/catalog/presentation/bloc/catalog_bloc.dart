import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'catalog_event.dart';
part 'catalog_state.dart';

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({
    required GetProductsPage getProductsPage,
    required GetCategories getCategories,
  }) : _getProductsPage = getProductsPage,
       _getCategories = getCategories,
       super(const CatalogState()) {
    on<CatalogStarted>(_onStarted);
    on<CatalogQueryChanged>(_onQuery);
    on<CatalogCategorySelected>(_onCategory);
    on<CatalogSortChanged>(_onSort);
    on<CatalogLoadMore>(_onLoadMore);
    on<CatalogRefreshed>(_onRefresh);
  }

  final GetProductsPage _getProductsPage;
  final GetCategories _getCategories;

  Future<void> _onStarted(
    CatalogStarted event,
    Emitter<CatalogState> emit,
  ) async {
    emit(state.copyWith(status: CatalogStatus.loading, error: null));
    final categories = await _getCategories();
    categories.fold(
      (_) {},
      (value) => emit(state.copyWith(categories: value)),
    );
    await _load(emit, page: 1, replace: true);
  }

  Future<void> _onQuery(
    CatalogQueryChanged event,
    Emitter<CatalogState> emit,
  ) async {
    emit(state.copyWith(query: event.query));
    await _load(emit, page: 1, replace: true);
  }

  Future<void> _onCategory(
    CatalogCategorySelected event,
    Emitter<CatalogState> emit,
  ) async {
    emit(state.copyWith(category: event.category, clearCategory: event.category == null));
    await _load(emit, page: 1, replace: true);
  }

  Future<void> _onSort(
    CatalogSortChanged event,
    Emitter<CatalogState> emit,
  ) async {
    emit(state.copyWith(sort: event.sort));
    await _load(emit, page: 1, replace: true);
  }

  Future<void> _onLoadMore(
    CatalogLoadMore event,
    Emitter<CatalogState> emit,
  ) async {
    if (!state.hasMore || state.status == CatalogStatus.loadingMore) return;
    emit(state.copyWith(status: CatalogStatus.loadingMore));
    await _load(emit, page: state.page + 1, replace: false);
  }

  Future<void> _onRefresh(
    CatalogRefreshed event,
    Emitter<CatalogState> emit,
  ) async {
    await _load(emit, page: 1, replace: true);
  }

  Future<void> _load(
    Emitter<CatalogState> emit, {
    required int page,
    required bool replace,
  }) async {
    final result = await _getProductsPage(
      page: page,
      query: state.query,
      category: state.category,
      sort: state.sort,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(status: CatalogStatus.failure, error: failure.message),
      ),
      (data) {
        final items = replace ? data.items : [...state.items, ...data.items];
        emit(
          state.copyWith(
            status: CatalogStatus.success,
            items: items,
            page: data.page,
            hasMore: data.hasMore,
            total: data.total,
            error: null,
          ),
        );
      },
    );
  }
}
