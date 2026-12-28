import 'package:ecommerce_app/core/notifications/push_notification_service.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  String _statusLabel(AppLocalizations l10n, OrderStatus status) {
    return switch (status) {
      OrderStatus.paid => l10n.statusPaid,
      OrderStatus.processing => l10n.statusProcessing,
      OrderStatus.shipped => l10n.statusShipped,
      OrderStatus.delivered => l10n.statusDelivered,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final orders = context.watch<OrdersCubit>().state.orders;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.orders)),
      body: orders.isEmpty
          ? EmptyView(
              message: l10n.emptyOrders,
              icon: Icons.receipt_long_outlined,
              actionLabel: l10n.browseProducts,
              action: () => context.go('/home'),
            )
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final order = orders[index];
                return ListTile(
                  title: Text('#${order.id.substring(0, 8)}'),
                  subtitle: Text(
                    '${DateFormat.yMMMd().format(order.createdAt)} · ${_statusLabel(l10n, order.status)}',
                  ),
                  trailing: PriceText(order.total),
                  onTap: () => context.push('/orders/${order.id}'),
                );
              },
            ),
    );
  }
}

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final orders = context.watch<OrdersCubit>().state.orders;
    ShopOrder? order;
    for (final item in orders) {
      if (item.id == orderId) order = item;
    }
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyView(message: l10n.somethingWentWrong),
      );
    }
    final statuses = OrderStatus.values;
    return Scaffold(
      appBar: AppBar(title: Text('#${order.id.substring(0, 8)}')),
      body: ListView(
        padding: const EdgeInsets.all(16) + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          Text(order.address.summary),
          const SizedBox(height: 16),
          ...statuses.map((status) {
            final reached = status.index <= order!.status.index;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                reached ? Icons.check_circle : Icons.radio_button_unchecked,
                color: reached ? Theme.of(context).colorScheme.primary : null,
              ),
              title: Text(switch (status) {
                OrderStatus.paid => l10n.statusPaid,
                OrderStatus.processing => l10n.statusProcessing,
                OrderStatus.shipped => l10n.statusShipped,
                OrderStatus.delivered => l10n.statusDelivered,
              }),
            );
          }),
          const Divider(),
          ...order.items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.product.title),
              subtitle: Text('${l10n.quantity} ${item.quantity}'),
              trailing: PriceText(item.lineTotal),
            ),
          ),
          const SizedBox(height: 12),
          PriceText(order.total, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          if (order.status != OrderStatus.delivered)
            AppButton(
              label: l10n.advanceStatus,
              outlined: true,
              onPressed: () async {
                await context.read<OrdersCubit>().advance(order!.id);
                if (!context.mounted) return;
                final latest = context.read<OrdersCubit>().state.orders.firstWhere(
                  (item) => item.id == orderId,
                  orElse: () => order!,
                );
                await context.read<PushNotificationService>().showOrderUpdate(
                  orderId: latest.id,
                  status: latest.status.name,
                );
              },
            ),
        ],
      ),
    );
  }
}
