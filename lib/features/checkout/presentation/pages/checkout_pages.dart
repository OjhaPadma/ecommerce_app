import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/offline/connectivity_cubit.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormBuilderState>();
  var _submitting = false;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final online = context.read<ConnectivityCubit>().state;
    if (!online) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.checkoutOffline)));
      return;
    }
    if (_formKey.currentState?.saveAndValidate() != true) return;
    final values = _formKey.currentState!.value;
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final cart = context.read<CartCubit>().state;
    if (cart.items.isEmpty) return;

    setState(() => _submitting = true);
    final address = Address(
      id: const Uuid().v4(),
      fullName: values['fullName'] as String,
      line1: values['line1'] as String,
      line2: values['line2'] as String? ?? '',
      city: values['city'] as String,
      state: values['state'] as String,
      postalCode: values['postalCode'] as String,
      country: values['country'] as String,
      phone: values['phone'] as String,
    );
    await getIt<AddressRepository>().save(address);

    final payment = await getIt<PaymentRepository>().charge(
      amountCents: cart.totals.amountInCents,
      currency: 'usd',
    );
    final paymentError = payment.fold((failure) => failure.message, (_) => null);
    if (paymentError != null) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(paymentError)));
      }
      return;
    }

    final orderResult = await getIt<OrderRepository>().placeOrder(
      address: address,
      items: cart.items,
      userId: user.id,
      promoCode: cart.promoCode,
    );
    await orderResult.fold((failure) async {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    }, (order) async {
      await context.read<CartCubit>().clear();
      if (mounted) context.go('/order-confirmation/${order.id}');
    });
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cart = context.watch<CartCubit>().state;
    final user = context.watch<AuthBloc>().state.user;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkout)),
      body: ListView(
        padding: const EdgeInsets.all(16) + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          Text(l10n.shippingAddress, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          FormBuilder(
            key: _formKey,
            child: Column(
              children: [
                FormBuilderTextField(
                  name: 'fullName',
                  initialValue: user?.displayName,
                  decoration: InputDecoration(labelText: l10n.fullName),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'line1',
                  decoration: InputDecoration(labelText: l10n.line1),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'line2',
                  decoration: InputDecoration(labelText: l10n.line2),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'city',
                  decoration: InputDecoration(labelText: l10n.city),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'state',
                  decoration: InputDecoration(labelText: l10n.state),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'postalCode',
                  decoration: InputDecoration(labelText: l10n.postalCode),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'country',
                  initialValue: 'United States',
                  decoration: InputDecoration(labelText: l10n.country),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
                const SizedBox(height: 12),
                FormBuilderTextField(
                  name: 'phone',
                  decoration: InputDecoration(labelText: l10n.phone),
                  validator: FormBuilderValidators.required(errorText: l10n.requiredField),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(l10n.paymentMethod, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.credit_card),
              title: Text(l10n.payWithStripe),
              subtitle: const Text('4242 4242 4242 4242'),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.orderSummary, style: Theme.of(context).textTheme.titleMedium),
          PriceText(cart.totals.total, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          AppButton(
            label: _submitting ? '…' : l10n.placeOrder,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.orderConfirmed)),
      body: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.check_circle, size: 72, color: Colors.green),
            const SizedBox(height: 16),
            Text(l10n.orderConfirmed, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(l10n.orderConfirmedBody, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('#${orderId.substring(0, 8)}'),
            const Spacer(),
            AppButton(
              label: l10n.viewOrders,
              onPressed: () => context.go('/orders'),
            ),
          ],
        ),
      ),
    );
  }
}
