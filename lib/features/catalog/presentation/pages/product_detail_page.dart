import 'package:cached_network_image/cached_network_image.dart';
import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/repositories/product_repository.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product? _product;
  List<Product> _related = [];
  String? _error;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final detail = await getIt<GetProductDetail>()(widget.productId);
    final related = await getIt<GetRelatedProducts>()(widget.productId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      detail.fold((failure) => _error = failure.message, (value) => _product = value);
      related.fold((_) {}, (value) => _related = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator.adaptive()));
    }
    final product = _product;
    if (product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(message: _error ?? l10n.somethingWentWrong, onRetry: _load),
      );
    }
    final reviews = getIt<ProductRepository>().reviewsFor(product);
    final wishlisted = context.watch<WishlistCubit>().state.contains(product.id);
    return Scaffold(
      appBar: AppBar(
        title: Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: l10n.wishlist,
            onPressed: () => context.read<WishlistCubit>().toggle(product),
            icon: Icon(wishlisted ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: AppButton(
                  label: l10n.addToCart,
                  icon: Icons.add_shopping_cart,
                  onPressed: () async {
                    await context.read<CartCubit>().add(product);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.addedToCart)),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: l10n.buyNow,
                  outlined: true,
                  onPressed: () async {
                    await context.read<CartCubit>().add(product);
                    if (context.mounted) context.push('/checkout');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        children: [
          SizedBox(
            height: 280,
            child: PageView(
              children: product.gallery
                  .map(
                    (url) => Hero(
                      tag: 'product-${product.id}',
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.contain,
                        memCacheWidth: 800,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    PriceText(product.price, style: Theme.of(context).textTheme.headlineSmall),
                    const Spacer(),
                    const Icon(Icons.star, color: Colors.amber),
                    Text('${product.rating} (${product.ratingCount})'),
                  ],
                ),
                const SizedBox(height: 16),
                Text(l10n.description, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(product.description),
                const SizedBox(height: 24),
                Text(l10n.reviews, style: Theme.of(context).textTheme.titleMedium),
                ...reviews.map(
                  (review) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(review.author),
                    subtitle: Text(review.body),
                    trailing: Text(review.rating.toStringAsFixed(1)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(l10n.relatedItems, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          SizedBox(
            height: 260,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _related.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final related = _related[index];
                return SizedBox(
                  width: 160,
                  child: ProductCard(
                    product: related,
                    onTap: () => context.push('/product/${related.id}'),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
