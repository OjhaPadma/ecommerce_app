import 'dart:async';

import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CartState extends Equatable {
  const CartState({
    this.items = const [],
    this.promoCode,
    this.promoError,
  });

  final List<CartItem> items;
  final String? promoCode;
  final String? promoError;

  double get subtotal =>
      items.fold<double>(0, (total, item) => total + item.lineTotal);

  CartTotals get totals =>
      CartCalculator.calculate(subtotal: subtotal, promoCode: promoCode);

  int get itemCount => items.fold<int>(0, (total, item) => total + item.quantity);

  CartState copyWith({
    List<CartItem>? items,
    String? promoCode,
    bool clearPromo = false,
    String? promoError,
  }) {
    return CartState(
      items: items ?? this.items,
      promoCode: clearPromo ? null : (promoCode ?? this.promoCode),
      promoError: promoError,
    );
  }

  @override
  List<Object?> get props => [items, promoCode, promoError];
}

class CartCubit extends Cubit<CartState> {
  CartCubit(this._repository) : super(const CartState()) {
    _subscription = _repository.watchItems().listen((items) {
      emit(state.copyWith(items: items));
    });
  }

  final CartRepository _repository;
  StreamSubscription<List<CartItem>>? _subscription;

  Future<void> add(Product product, {int quantity = 1}) =>
      _repository.add(product, quantity: quantity);

  Future<void> setQuantity(int productId, int quantity) =>
      _repository.setQuantity(productId, quantity);

  Future<void> remove(int productId) => _repository.remove(productId);

  Future<void> clear() async {
    await _repository.clear();
    emit(state.copyWith(clearPromo: true));
  }

  Future<void> mergeOnLogin() async {
    await _repository.mergeOnLogin();
    await reload();
  }

  Future<void> reload() async {
    emit(state.copyWith(items: await _repository.loadItems()));
  }

  void applyPromo(String code) {
    final promo = CartCalculator.findPromo(code);
    if (promo == null) {
      emit(state.copyWith(promoError: 'invalid', clearPromo: true));
      return;
    }
    emit(state.copyWith(promoCode: promo.code, promoError: null));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

class WishlistState extends Equatable {
  const WishlistState(this.items);

  final List<Product> items;

  bool contains(int id) => items.any((item) => item.id == id);

  @override
  List<Object?> get props => [items];
}

class WishlistCubit extends Cubit<WishlistState> {
  WishlistCubit(this._repository) : super(const WishlistState([])) {
    _subscription = _repository.watchItems().listen((items) {
      emit(WishlistState(items));
    });
  }

  final WishlistRepository _repository;
  StreamSubscription<List<Product>>? _subscription;

  Future<void> toggle(Product product) => _repository.toggle(product);

  Future<void> reload() async {
    emit(WishlistState(await _repository.loadItems()));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

class OrdersState extends Equatable {
  const OrdersState({this.orders = const [], this.message});

  final List<ShopOrder> orders;
  final String? message;

  @override
  List<Object?> get props => [orders, message];
}

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repository) : super(const OrdersState()) {
    _subscription = _repository.watchOrders().listen((orders) {
      emit(OrdersState(orders: orders));
    });
  }

  final OrderRepository _repository;
  StreamSubscription<List<ShopOrder>>? _subscription;

  Future<void> advance(String id) async {
    await _repository.advanceStatus(id);
    await reload();
  }

  Future<void> reload() async {
    emit(OrdersState(orders: await _repository.loadOrders()));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
