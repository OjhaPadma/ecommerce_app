import 'package:equatable/equatable.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';

class CartItem extends Equatable {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);

  Map<String, dynamic> toMap() => {
    'product': {
      'id': product.id,
      'title': product.title,
      'price': product.price,
      'description': product.description,
      'category': product.category,
      'image': product.image,
      'rating': product.rating,
      'ratingCount': product.ratingCount,
    },
    'quantity': quantity,
  };

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final product = Map<String, dynamic>.from(map['product'] as Map);
    return CartItem(
      product: Product(
        id: product['id'] as int,
        title: product['title'] as String,
        price: (product['price'] as num).toDouble(),
        description: product['description'] as String,
        category: product['category'] as String,
        image: product['image'] as String,
        rating: (product['rating'] as num).toDouble(),
        ratingCount: product['ratingCount'] as int,
      ),
      quantity: map['quantity'] as int,
    );
  }

  @override
  List<Object?> get props => [product, quantity];
}

class Address extends Equatable {
  const Address({
    required this.id,
    required this.fullName,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.phone,
  });

  final String id;
  final String fullName;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final String phone;

  String get summary => '$line1, $city, $state $postalCode';

  Map<String, dynamic> toMap() => {
    'id': id,
    'fullName': fullName,
    'line1': line1,
    'line2': line2,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'country': country,
    'phone': phone,
  };

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      id: map['id'] as String,
      fullName: map['fullName'] as String,
      line1: map['line1'] as String,
      line2: map['line2'] as String? ?? '',
      city: map['city'] as String,
      state: map['state'] as String,
      postalCode: map['postalCode'] as String,
      country: map['country'] as String,
      phone: map['phone'] as String,
    );
  }

  @override
  List<Object?> get props => [
    id,
    fullName,
    line1,
    line2,
    city,
    state,
    postalCode,
    country,
    phone,
  ];
}

enum OrderStatus { paid, processing, shipped, delivered }

class ShopOrder extends Equatable {
  const ShopOrder({
    required this.id,
    required this.userId,
    required this.items,
    required this.address,
    required this.status,
    required this.createdAt,
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.tax,
    required this.total,
    this.promoCode,
  });

  final String id;
  final String userId;
  final List<CartItem> items;
  final Address address;
  final OrderStatus status;
  final DateTime createdAt;
  final double subtotal;
  final double discount;
  final double shipping;
  final double tax;
  final double total;
  final String? promoCode;

  ShopOrder copyWith({OrderStatus? status}) {
    return ShopOrder(
      id: id,
      userId: userId,
      items: items,
      address: address,
      status: status ?? this.status,
      createdAt: createdAt,
      subtotal: subtotal,
      discount: discount,
      shipping: shipping,
      tax: tax,
      total: total,
      promoCode: promoCode,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'items': items.map((item) => item.toMap()).toList(),
    'address': address.toMap(),
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'subtotal': subtotal,
    'discount': discount,
    'shipping': shipping,
    'tax': tax,
    'total': total,
    'promoCode': promoCode,
  };

  factory ShopOrder.fromMap(Map<String, dynamic> map) {
    return ShopOrder(
      id: map['id'] as String,
      userId: map['userId'] as String,
      items: (map['items'] as List)
          .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList(),
      address: Address.fromMap(Map<String, dynamic>.from(map['address'] as Map)),
      status: OrderStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => OrderStatus.paid,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
      subtotal: (map['subtotal'] as num).toDouble(),
      discount: (map['discount'] as num).toDouble(),
      shipping: (map['shipping'] as num).toDouble(),
      tax: (map['tax'] as num).toDouble(),
      total: (map['total'] as num).toDouble(),
      promoCode: map['promoCode'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    items,
    address,
    status,
    createdAt,
    total,
    promoCode,
  ];
}
