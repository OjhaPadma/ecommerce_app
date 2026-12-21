import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';

abstract class CartRepository {
  Stream<List<CartItem>> watchItems();
  Future<List<CartItem>> loadItems();
  Future<void> add(Product product, {int quantity = 1});
  Future<void> setQuantity(int productId, int quantity);
  Future<void> remove(int productId);
  Future<void> clear();
  Future<void> mergeOnLogin();
}

abstract class WishlistRepository {
  Stream<List<Product>> watchItems();
  Future<List<Product>> loadItems();
  Future<void> toggle(Product product);
  bool contains(int productId);
}

abstract class OrderRepository {
  Stream<List<ShopOrder>> watchOrders();
  Future<List<ShopOrder>> loadOrders();
  Future<ShopOrder?> getById(String id);
  Future<Result<ShopOrder>> placeOrder({
    required Address address,
    required List<CartItem> items,
    required String userId,
    String? promoCode,
  });
  Future<Result<ShopOrder>> advanceStatus(String orderId);
}

abstract class AddressRepository {
  Future<List<Address>> load();
  Future<void> save(Address address);
  Future<void> delete(String id);
}

abstract class PaymentRepository {
  Future<Result<String>> charge({required int amountCents, required String currency});
}
