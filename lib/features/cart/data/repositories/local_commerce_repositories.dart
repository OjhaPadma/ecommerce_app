import 'dart:async';

import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/storage/hive_boxes.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/data/repositories/local_auth_repository.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class LocalCartRepository implements CartRepository {
  LocalCartRepository({
    required SessionStore session,
    Box<dynamic>? box,
  }) : _session = session,
       _box = box ?? Hive.box<dynamic>(HiveBoxes.cart);

  final SessionStore _session;
  final Box<dynamic> _box;
  final _controller = StreamController<List<CartItem>>.broadcast();

  String get _key => _session.userId;

  @override
  Stream<List<CartItem>> watchItems() async* {
    yield await loadItems();
    yield* _controller.stream;
  }

  @override
  Future<List<CartItem>> loadItems() async {
    final raw = _box.get(_key);
    if (raw is! List) return [];
    return raw
        .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> _save(List<CartItem> items) async {
    await _box.put(_key, items.map((item) => item.toMap()).toList());
    _controller.add(items);
  }

  @override
  Future<void> add(Product product, {int quantity = 1}) async {
    final items = await loadItems();
    final index = items.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      items[index] = items[index].copyWith(
        quantity: items[index].quantity + quantity,
      );
    } else {
      items.add(CartItem(product: product, quantity: quantity));
    }
    await _save(items);
  }

  @override
  Future<void> setQuantity(int productId, int quantity) async {
    final items = await loadItems();
    if (quantity <= 0) {
      items.removeWhere((item) => item.product.id == productId);
    } else {
      final index = items.indexWhere((item) => item.product.id == productId);
      if (index >= 0) {
        items[index] = items[index].copyWith(quantity: quantity);
      }
    }
    await _save(items);
  }

  @override
  Future<void> remove(int productId) => setQuantity(productId, 0);

  @override
  Future<void> clear() => _save(const []);

  @override
  Future<void> mergeOnLogin() async {
    final guest = _box.get('guest');
    if (guest is! List || _key == 'guest') return;
    final userItems = await loadItems();
    final guestItems = guest
        .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList();
    for (final guestItem in guestItems) {
      final index = userItems.indexWhere(
        (item) => item.product.id == guestItem.product.id,
      );
      if (index >= 0) {
        userItems[index] = userItems[index].copyWith(
          quantity: userItems[index].quantity + guestItem.quantity,
        );
      } else {
        userItems.add(guestItem);
      }
    }
    await _box.delete('guest');
    await _save(userItems);
  }
}

class LocalWishlistRepository implements WishlistRepository {
  LocalWishlistRepository({
    required SessionStore session,
    Box<dynamic>? box,
  }) : _session = session,
       _box = box ?? Hive.box<dynamic>(HiveBoxes.wishlist);

  final SessionStore _session;
  final Box<dynamic> _box;
  final _controller = StreamController<List<Product>>.broadcast();

  @override
  Stream<List<Product>> watchItems() async* {
    yield await loadItems();
    yield* _controller.stream;
  }

  @override
  Future<List<Product>> loadItems() async {
    final raw = _box.get(_session.userId);
    if (raw is! List) return [];
    return raw
        .map((item) => CartItem.fromMap({'product': item, 'quantity': 1}).product)
        .toList();
  }

  @override
  bool contains(int productId) {
    final raw = _box.get(_session.userId);
    if (raw is! List) return false;
    return raw.any((item) => (item as Map)['id'] == productId);
  }

  @override
  Future<void> toggle(Product product) async {
    final items = await loadItems();
    final exists = items.any((item) => item.id == product.id);
    if (exists) {
      items.removeWhere((item) => item.id == product.id);
    } else {
      items.add(product);
    }
    await _box.put(
      _session.userId,
      items.map((item) => CartItem(product: item, quantity: 1).toMap()['product']).toList(),
    );
    _controller.add(items);
  }
}

class LocalOrderRepository implements OrderRepository {
  LocalOrderRepository({
    required SessionStore session,
    Box<dynamic>? box,
  }) : _session = session,
       _box = box ?? Hive.box<dynamic>(HiveBoxes.orders);

  final SessionStore _session;
  final Box<dynamic> _box;
  final _controller = StreamController<List<ShopOrder>>.broadcast();

  @override
  Stream<List<ShopOrder>> watchOrders() async* {
    yield await loadOrders();
    yield* _controller.stream;
  }

  @override
  Future<List<ShopOrder>> loadOrders() async {
    final raw = _box.get(_session.userId);
    if (raw is! List) return [];
    final orders = raw
        .map((item) => ShopOrder.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<ShopOrder?> getById(String id) async {
    final orders = await loadOrders();
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  @override
  Future<Result<ShopOrder>> placeOrder({
    required Address address,
    required List<CartItem> items,
    required String userId,
    String? promoCode,
  }) async {
    final totals = CartCalculator.calculate(
      subtotal: items.fold<double>(0, (total, item) => total + item.lineTotal),
      promoCode: promoCode,
    );
    final order = ShopOrder(
      id: const Uuid().v4(),
      userId: userId,
      items: items,
      address: address,
      status: OrderStatus.paid,
      createdAt: DateTime.now(),
      subtotal: totals.subtotal,
      discount: totals.discount,
      shipping: totals.shipping,
      tax: totals.tax,
      total: totals.total,
      promoCode: promoCode,
    );
    final existing = await loadOrders();
    existing.insert(0, order);
    await _box.put(
      _session.userId,
      existing.map((item) => item.toMap()).toList(),
    );
    _controller.add(existing);
    return Success(order);
  }

  @override
  Future<Result<ShopOrder>> advanceStatus(String orderId) async {
    final orders = await loadOrders();
    final index = orders.indexWhere((order) => order.id == orderId);
    if (index < 0) {
      return const FailureResult(ServerFailure('Order not found'));
    }
    final current = orders[index];
    final next = switch (current.status) {
      OrderStatus.paid => OrderStatus.processing,
      OrderStatus.processing => OrderStatus.shipped,
      OrderStatus.shipped => OrderStatus.delivered,
      OrderStatus.delivered => OrderStatus.delivered,
    };
    orders[index] = current.copyWith(status: next);
    await _box.put(_session.userId, orders.map((item) => item.toMap()).toList());
    _controller.add(orders);
    return Success(orders[index]);
  }
}

class LocalAddressRepository implements AddressRepository {
  LocalAddressRepository({
    required SessionStore session,
    Box<dynamic>? box,
  }) : _session = session,
       _box = box ?? Hive.box<dynamic>(HiveBoxes.addresses);

  final SessionStore _session;
  final Box<dynamic> _box;

  @override
  Future<List<Address>> load() async {
    final raw = _box.get(_session.userId);
    if (raw is! List) return [];
    return raw
        .map((item) => Address.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  @override
  Future<void> save(Address address) async {
    final items = await load();
    final index = items.indexWhere((item) => item.id == address.id);
    if (index >= 0) {
      items[index] = address;
    } else {
      items.add(address);
    }
    await _box.put(_session.userId, items.map((item) => item.toMap()).toList());
  }

  @override
  Future<void> delete(String id) async {
    final items = await load();
    items.removeWhere((item) => item.id == id);
    await _box.put(_session.userId, items.map((item) => item.toMap()).toList());
  }
}

class DemoPaymentRepository implements PaymentRepository {
  @override
  Future<Result<String>> charge({
    required int amountCents,
    required String currency,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return Success('pi_demo_$amountCents');
  }
}
