import 'package:ecommerce_app/core/theme/app_theme.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/core/widgets/product_card.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('ProductCard shows title and reacts to tap', (tester) async {
    var tapped = false;
    const product = Product(
      id: 7,
      title: 'Fjallraven Backpack',
      price: 109.95,
      description: 'desc',
      category: 'bags',
      image: 'https://example.com/p.png',
      rating: 4.5,
      ratingCount: 10,
    );
    await tester.pumpWidget(
      _wrap(
        ProductCard(
          product: product,
          onTap: () => tapped = true,
        ),
      ),
    );
    expect(find.text('Fjallraven Backpack'), findsOneWidget);
    await tester.tap(find.byType(ProductCard));
    expect(tapped, isTrue);
  });

  test('category labels are capitalised and spelled correctly', () {
    expect(categoryLabel('jewelery'), 'Jewelry');
    expect(categoryLabel("men's clothing"), "Men's clothing");
  });

  testWidgets('ErrorView retry is available', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(
        ErrorView(
          message: 'offline',
          onRetry: () => retried = true,
        ),
      ),
    );
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('shell-like navigation bar exposes five destinations', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          bottomNavigationBar: NavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.grid_view), label: 'Categories'),
              NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Cart'),
              NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
              NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });
}
