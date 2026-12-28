import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final _promo = TextEditingController();
  late final StreamSubscription<CartState> _cartChanges;

  @override
  void initState() {
    super.initState();
    // This tab stays alive after checkout, so empty the used code by hand.
    _cartChanges = context.read<CartCubit>().stream.listen((state) {
      if (state.items.isEmpty && state.promoCode == null) _promo.clear();
    });
  }

  @override
  void dispose() {
    _cartChanges.cancel();
    _promo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<CartCubit>().state;
    if (state.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.cart)),
        body: EmptyView(
          message: l10n.emptyCart,
          icon: Icons.shopping_cart_outlined,
          actionLabel: l10n.browseProducts,
          action: () => context.go('/home'),
        ),
      );
    }
    final totals = state.totals;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cart)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppButton(
            label: l10n.checkout,
            onPressed: () => context.push('/checkout'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...state.items.map((item) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                contentPadding: const EdgeInsets.only(left: 16, right: 4),
                leading: CachedNetworkImage(
                  imageUrl: item.product.image,
                  width: 56,
                  memCacheWidth: 112,
                ),
                title: Text(item.product.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: PriceText(item.lineTotal),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.remove,
                      onPressed: () => context.read<CartCubit>().setQuantity(
                        item.product.id,
                        item.quantity - 1,
                      ),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('${item.quantity}', semanticsLabel: '${l10n.quantity} ${item.quantity}'),
                    IconButton(
                      onPressed: () => context.read<CartCubit>().setQuantity(
                        item.product.id,
                        item.quantity + 1,
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promo,
                  decoration: InputDecoration(labelText: l10n.promoCode),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  context.read<CartCubit>().applyPromo(_promo.text);
                  final error = context.read<CartCubit>().state.promoError;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(error == 'invalid' ? l10n.invalidPromo : l10n.promoApplied),
                    ),
                  );
                },
                child: Text(l10n.apply),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Line(label: l10n.subtotal, amount: totals.subtotal),
          if (totals.discount > 0) _Line(label: l10n.discount, amount: -totals.discount),
          _Line(
            label: l10n.shipping,
            amount: totals.shipping,
            freeLabel: totals.shipping == 0 ? l10n.free : null,
          ),
          _Line(label: l10n.tax, amount: totals.tax),
          const Divider(),
          _Line(label: l10n.total, amount: totals.total, bold: true),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.amount,
    this.bold = false,
    this.freeLabel,
  });

  final String label;
  final double amount;
  final bool bold;
  final String? freeLabel;

  @override
  Widget build(BuildContext context) {
    final style = bold ? Theme.of(context).textTheme.titleMedium : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          if (freeLabel != null)
            Text(freeLabel!, style: style)
          else
            PriceText(amount, style: style),
        ],
      ),
    );
  }
}

class WishlistPage extends StatelessWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = context.watch<WishlistCubit>().state.items;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.wishlist)),
      body: items.isEmpty
          ? EmptyView(message: l10n.emptyWishlist, icon: Icons.favorite_outline)
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemBuilder: (context, index) {
                final product = items[index];
                return ProductCard(
                  product: product,
                  wishlisted: true,
                  onWishlist: () => context.read<WishlistCubit>().toggle(product),
                  onTap: () => context.push('/product/${product.id}'),
                );
              },
            ),
    );
  }
}
