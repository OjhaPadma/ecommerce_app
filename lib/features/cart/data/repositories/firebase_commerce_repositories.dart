import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/data/repositories/local_auth_repository.dart';
import 'package:ecommerce_app/features/cart/data/repositories/local_commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:uuid/uuid.dart';

class FirebaseCartRepository implements CartRepository {
  FirebaseCartRepository({
    required SessionStore session,
    FirebaseFirestore? firestore,
    LocalCartRepository? localFallback,
  }) : _session = session,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _local = localFallback;

  final SessionStore _session;
  final FirebaseFirestore _firestore;
  final LocalCartRepository? _local;

  CollectionReference<Map<String, dynamic>> get _col => _firestore
      .collection('users')
      .doc(_session.userId)
      .collection('cart');

  @override
  Stream<List<CartItem>> watchItems() {
    if (_session.userId == 'guest') {
      return _local?.watchItems() ?? Stream.value(const []);
    }
    return _col.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => CartItem.fromMap(doc.data()))
          .toList(),
    );
  }

  @override
  Future<List<CartItem>> loadItems() async {
    if (_session.userId == 'guest') {
      return _local?.loadItems() ?? [];
    }
    final snapshot = await _col.get();
    return snapshot.docs.map((doc) => CartItem.fromMap(doc.data())).toList();
  }

  @override
  Future<void> add(Product product, {int quantity = 1}) async {
    if (_session.userId == 'guest') {
      await _local?.add(product, quantity: quantity);
      return;
    }
    final existing = await _col.doc('${product.id}').get();
    final current = existing.data();
    final nextQty = (current == null ? 0 : CartItem.fromMap(current).quantity) + quantity;
    await _col.doc('${product.id}').set(
      CartItem(product: product, quantity: nextQty).toMap(),
    );
  }

  @override
  Future<void> setQuantity(int productId, int quantity) async {
    if (_session.userId == 'guest') {
      await _local?.setQuantity(productId, quantity);
      return;
    }
    if (quantity <= 0) {
      await _col.doc('$productId').delete();
      return;
    }
    final existing = await _col.doc('$productId').get();
    final data = existing.data();
    if (data == null) return;
    final item = CartItem.fromMap(data).copyWith(quantity: quantity);
    await _col.doc('$productId').set(item.toMap());
  }

  @override
  Future<void> remove(int productId) => setQuantity(productId, 0);

  @override
  Future<void> clear() async {
    if (_session.userId == 'guest') {
      await _local?.clear();
      return;
    }
    final snapshot = await _col.get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  @override
  Future<void> mergeOnLogin() async {
    await _local?.mergeOnLogin();
    final localItems = await _local?.loadItems() ?? [];
    for (final item in localItems) {
      await add(item.product, quantity: item.quantity);
    }
  }
}

class FirebaseWishlistRepository implements WishlistRepository {
  FirebaseWishlistRepository({
    required SessionStore session,
    FirebaseFirestore? firestore,
    LocalWishlistRepository? localFallback,
  }) : _session = session,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _local = localFallback;

  final SessionStore _session;
  final FirebaseFirestore _firestore;
  final LocalWishlistRepository? _local;

  CollectionReference<Map<String, dynamic>> get _col => _firestore
      .collection('users')
      .doc(_session.userId)
      .collection('wishlist');

  @override
  Stream<List<Product>> watchItems() {
    if (_session.userId == 'guest') {
      return _local?.watchItems() ?? Stream.value(const []);
    }
    return _col.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => CartItem.fromMap({'product': doc.data(), 'quantity': 1}).product)
          .toList(),
    );
  }

  @override
  Future<List<Product>> loadItems() async {
    if (_session.userId == 'guest') return _local?.loadItems() ?? [];
    final snapshot = await _col.get();
    return snapshot.docs
        .map((doc) => CartItem.fromMap({'product': doc.data(), 'quantity': 1}).product)
        .toList();
  }

  @override
  bool contains(int productId) {
    return _local?.contains(productId) ?? false;
  }

  @override
  Future<void> toggle(Product product) async {
    if (_session.userId == 'guest') {
      await _local?.toggle(product);
      return;
    }
    final doc = _col.doc('${product.id}');
    final existing = await doc.get();
    if (existing.exists) {
      await doc.delete();
    } else {
      await doc.set(CartItem(product: product, quantity: 1).toMap()['product'] as Map<String, dynamic>);
    }
  }
}

class FirebaseOrderRepository implements OrderRepository {
  FirebaseOrderRepository({
    required SessionStore session,
    FirebaseFirestore? firestore,
  }) : _session = session,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final SessionStore _session;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('orders');

  @override
  Stream<List<ShopOrder>> watchOrders() {
    return _col
        .where('userId', isEqualTo: _session.userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return ShopOrder.fromMap(data);
          }).toList(),
        );
  }

  @override
  Future<List<ShopOrder>> loadOrders() async {
    final snapshot = await _col
        .where('userId', isEqualTo: _session.userId)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return ShopOrder.fromMap(data);
    }).toList();
  }

  @override
  Future<ShopOrder?> getById(String id) async {
    final doc = await _col.doc(id).get();
    final data = doc.data();
    if (data == null) return null;
    data['id'] = doc.id;
    return ShopOrder.fromMap(data);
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
    final id = const Uuid().v4();
    final order = ShopOrder(
      id: id,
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
    final map = order.toMap();
    await _col.doc(id).set(map);
    return Success(order);
  }

  @override
  Future<Result<ShopOrder>> advanceStatus(String orderId) async {
    final current = await getById(orderId);
    if (current == null) {
      return const FailureResult(ServerFailure('Order not found'));
    }
    final next = switch (current.status) {
      OrderStatus.paid => OrderStatus.processing,
      OrderStatus.processing => OrderStatus.shipped,
      OrderStatus.shipped => OrderStatus.delivered,
      OrderStatus.delivered => OrderStatus.delivered,
    };
    await _col.doc(orderId).update({'status': next.name});
    return Success(current.copyWith(status: next));
  }
}

class FirebaseAddressRepository implements AddressRepository {
  FirebaseAddressRepository({
    required SessionStore session,
    FirebaseFirestore? firestore,
  }) : _session = session,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final SessionStore _session;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col => _firestore
      .collection('users')
      .doc(_session.userId)
      .collection('addresses');

  @override
  Future<List<Address>> load() async {
    final snapshot = await _col.get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return Address.fromMap(data);
    }).toList();
  }

  @override
  Future<void> save(Address address) => _col.doc(address.id).set(address.toMap());

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}

class StripePaymentRepository implements PaymentRepository {
  StripePaymentRepository({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;

  @override
  Future<Result<String>> charge({
    required int amountCents,
    required String currency,
  }) async {
    try {
      final callable = _functions.httpsCallable('createPaymentIntent');
      final result = await callable.call<Map<String, dynamic>>({
        'amount': amountCents,
        'currency': currency,
      });
      final id = result.data['id'] as String? ?? result.data['paymentIntentId'] as String?;
      if (id == null) {
        return const FailureResult(ServerFailure('Missing payment intent'));
      }
      return Success(id);
    } catch (error) {
      return FailureResult(ServerFailure(error.toString()));
    }
  }
}
