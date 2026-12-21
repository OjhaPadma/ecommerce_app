import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/features/catalog/domain/repositories/product_repository.dart';

class GetProductsPage {
  const GetProductsPage(this._repository);

  final ProductRepository _repository;

  Future<Result<ProductPage>> call({
    required int page,
    String query = '',
    String? category,
    ProductSort sort = ProductSort.newest,
  }) {
    return _repository.getProductsPage(
      page: page,
      query: query,
      category: category,
      sort: sort,
    );
  }
}

class GetProductDetail {
  const GetProductDetail(this._repository);

  final ProductRepository _repository;

  Future<Result<Product>> call(int id) => _repository.getProduct(id);
}

class GetCategories {
  const GetCategories(this._repository);

  final ProductRepository _repository;

  Future<Result<List<String>>> call() => _repository.getCategories();
}

class GetRelatedProducts {
  const GetRelatedProducts(this._repository);

  final ProductRepository _repository;

  Future<Result<List<Product>>> call(int id) => _repository.getRelated(id);
}

class PromoRule {
  const PromoRule({
    required this.code,
    required this.percentOff,
    required this.freeShipping,
  });

  final String code;
  final double percentOff;
  final bool freeShipping;
}

class CartTotals {
  const CartTotals({
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.tax,
    required this.total,
  });

  final double subtotal;
  final double discount;
  final double shipping;
  final double tax;
  final double total;

  int get amountInCents => (total * 100).round();
}

class CartCalculator {
  static const defaultPromos = <PromoRule>[
    PromoRule(code: 'SAVE10', percentOff: 0.10, freeShipping: false),
    PromoRule(code: 'FREESHIP', percentOff: 0, freeShipping: true),
    PromoRule(code: 'WELCOME20', percentOff: 0.20, freeShipping: false),
  ];

  static PromoRule? findPromo(String? code, {List<PromoRule> rules = defaultPromos}) {
    if (code == null || code.trim().isEmpty) return null;
    final normalized = code.trim().toUpperCase();
    for (final rule in rules) {
      if (rule.code == normalized) return rule;
    }
    return null;
  }

  static CartTotals calculate({
    required double subtotal,
    String? promoCode,
    List<PromoRule> rules = defaultPromos,
  }) {
    final promo = findPromo(promoCode, rules: rules);
    final discount = promo == null ? 0.0 : subtotal * promo.percentOff;
    final afterDiscount = subtotal - discount;
    final freeShipping =
        promo?.freeShipping == true ||
        afterDiscount >= AppConfig.freeShippingThreshold;
    final shipping = freeShipping || afterDiscount == 0
        ? 0.0
        : AppConfig.shippingFee;
    final tax = afterDiscount * AppConfig.taxRate;
    final total = afterDiscount + shipping + tax;
    return CartTotals(
      subtotal: _round(subtotal),
      discount: _round(discount),
      shipping: _round(shipping),
      tax: _round(tax),
      total: _round(total),
    );
  }

  static double _round(double value) =>
      double.parse(value.toStringAsFixed(2));
}
