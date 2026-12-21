import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CartCalculator', () {
    test('applies SAVE10 percent discount and tax', () {
      final totals = CartCalculator.calculate(subtotal: 120, promoCode: 'save10');
      expect(totals.discount, 12);
      expect(totals.shipping, 0);
      expect(totals.tax, 8.64);
      expect(totals.total, 116.64);
      expect(totals.amountInCents, 11664);
    });

    test('applies FREESHIP without changing subtotal', () {
      final totals = CartCalculator.calculate(subtotal: 20, promoCode: 'FREESHIP');
      expect(totals.discount, 0);
      expect(totals.shipping, 0);
      expect(totals.tax, 1.6);
      expect(totals.total, 21.6);
    });

    test('charges shipping below free threshold', () {
      final totals = CartCalculator.calculate(subtotal: 20);
      expect(totals.shipping, AppConfig.shippingFee);
    });

    test('rejects unknown promo codes', () {
      expect(CartCalculator.findPromo('NOPE'), isNull);
    });
  });
}
