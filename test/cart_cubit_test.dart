import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

class _MockOrderRepository extends Mock implements OrderRepository {}

class _FakeOrder extends Fake implements ShopOrder {}

void main() {
  const item = CartItem(
    product: Product(
      id: 3,
      title: 'Cotton Jacket',
      price: 55.99,
      description: '',
      category: "men's clothing",
      image: '',
      rating: 4.7,
      ratingCount: 500,
    ),
    quantity: 2,
  );
  late _MockCartRepository repository;
  late CartCubit cubit;

  setUp(() {
    repository = _MockCartRepository();
    when(() => repository.watchItems()).thenAnswer((_) => const Stream.empty());
    when(() => repository.mergeOnLogin()).thenAnswer((_) async {});
    when(() => repository.loadItems()).thenAnswer((_) async => [item]);
    when(() => repository.clear()).thenAnswer((_) async {});
    cubit = CartCubit(repository);
  });

  tearDown(() => cubit.close());

  test('signing in shows the saved cart', () async {
    await cubit.mergeOnLogin();
    expect(cubit.state.items, [item]);
  });

  test('clearing the cart drops the promo code', () async {
    cubit.applyPromo('SAVE10');
    expect(cubit.state.promoCode, 'SAVE10');
    await cubit.clear();
    expect(cubit.state.promoCode, isNull);
  });

  test('advancing an order waits for the new status', () async {
    final orders = _MockOrderRepository();
    final updated = _FakeOrder();
    when(orders.watchOrders).thenAnswer((_) => const Stream.empty());
    when(() => orders.advanceStatus('1')).thenAnswer((_) async => Success(updated));
    when(orders.loadOrders).thenAnswer((_) async => [updated]);
    final ordersCubit = OrdersCubit(orders);
    addTearDown(ordersCubit.close);

    await ordersCubit.advance('1');
    expect(ordersCubit.state.orders, [updated]);
  });
}
