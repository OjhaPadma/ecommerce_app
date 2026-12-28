import 'dart:async';

import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/core/widgets/shimmer_grid.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this.fixedCategory});

  final String? fixedCategory;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    if (widget.fixedCategory != null) {
      context.read<CatalogBloc>().add(CatalogCategorySelected(widget.fixedCategory));
    }
  }

  void _onScroll() {
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 240) {
      context.read<CatalogBloc>().add(const CatalogLoadMore());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fixedCategory ?? l10n.appName),
        actions: [
          IconButton(
            tooltip: l10n.wishlist,
            onPressed: () => context.push('/wishlist'),
            icon: const Icon(Icons.favorite_outline),
          ),
          PopupMenuButton<ProductSort>(
            tooltip: l10n.sortBy,
            onSelected: (sort) =>
                context.read<CatalogBloc>().add(CatalogSortChanged(sort)),
            itemBuilder: (context) => [
              PopupMenuItem(value: ProductSort.newest, child: Text(l10n.sortNewest)),
              PopupMenuItem(value: ProductSort.priceLow, child: Text(l10n.sortPriceLow)),
              PopupMenuItem(value: ProductSort.priceHigh, child: Text(l10n.sortPriceHigh)),
              PopupMenuItem(value: ProductSort.rating, child: Text(l10n.sortRating)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SearchBar(
              controller: _search,
              hintText: l10n.searchProducts,
              leading: const Icon(Icons.search),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 320), () {
                  context.read<CatalogBloc>().add(CatalogQueryChanged(value));
                });
              },
            ),
          ),
          if (widget.fixedCategory == null)
            BlocBuilder<CatalogBloc, CatalogState>(
              buildWhen: (prev, next) => prev.categories != next.categories || prev.category != next.category,
              builder: (context, state) {
                return SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(l10n.allCategories),
                          selected: state.category == null,
                          onSelected: (_) => context.read<CatalogBloc>().add(
                            const CatalogCategorySelected(null),
                          ),
                        ),
                      ),
                      ...state.categories.map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(categoryLabel(category)),
                            selected: state.category == category,
                            onSelected: (_) => context.read<CatalogBloc>().add(
                              CatalogCategorySelected(category),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          Expanded(
            child: BlocBuilder<CatalogBloc, CatalogState>(
              builder: (context, state) {
                if (state.status == CatalogStatus.loading ||
                    state.status == CatalogStatus.initial) {
                  return const ShimmerGrid();
                }
                if (state.status == CatalogStatus.failure && state.items.isEmpty) {
                  return ErrorView(
                    message: state.error ?? l10n.somethingWentWrong,
                    onRetry: () =>
                        context.read<CatalogBloc>().add(const CatalogStarted()),
                  );
                }
                if (state.items.isEmpty) {
                  return EmptyView(message: l10n.emptyCatalog, icon: Icons.search_off);
                }
                final wishlist = context.watch<WishlistCubit>().state;
                return RefreshIndicator(
                  onRefresh: () async {
                    context.read<CatalogBloc>().add(const CatalogRefreshed());
                  },
                  child: GridView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: state.items.length + (state.hasMore ? 1 : 0),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return const Center(child: CircularProgressIndicator.adaptive());
                      }
                      final product = state.items[index];
                      return ProductCard(
                        product: product,
                        wishlisted: wishlist.contains(product.id),
                        onWishlist: () =>
                            context.read<WishlistCubit>().toggle(product),
                        onTap: () => context.push('/product/${product.id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.categories)),
      body: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          if (state.categories.isEmpty) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }
          return ListView.separated(
            itemCount: state.categories.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final category = state.categories[index];
              return ListTile(
                title: Text(categoryLabel(category)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.read<CatalogBloc>().add(CatalogCategorySelected(category));
                  context.go('/home');
                },
              );
            },
          );
        },
      ),
    );
  }
}
