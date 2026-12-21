import 'dart:async';

import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/storage/settings_store.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ecommerce_app/features/auth/presentation/pages/auth_pages.dart';
import 'package:ecommerce_app/features/cart/presentation/pages/cart_pages.dart';
import 'package:ecommerce_app/features/catalog/presentation/pages/app_shell.dart';
import 'package:ecommerce_app/features/catalog/presentation/pages/catalog_pages.dart';
import 'package:ecommerce_app/features/catalog/presentation/pages/product_detail_page.dart';
import 'package:ecommerce_app/features/checkout/presentation/pages/checkout_pages.dart';
import 'package:ecommerce_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:ecommerce_app/features/orders/presentation/pages/order_pages.dart';
import 'package:ecommerce_app/features/profile/presentation/pages/profile_pages.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

GoRouter createRouter(AuthBloc authBloc) {
  final settings = getIt<SettingsStore>();
  return GoRouter(
    initialLocation: '/home',
    debugLogDiagnostics: kDebugMode,
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final onboarded = settings.onboarded;
      final authStatus = authBloc.state.status;
      final loggedIn = authBloc.state.isAuthenticated;
      final public = {
        '/onboarding',
        '/login',
        '/register',
        '/forgot-password',
      };
      if (!onboarded && loc != '/onboarding') return '/onboarding';
      if (onboarded && loc == '/onboarding') return '/login';
      if (authStatus == AuthStatus.unknown) return null;
      if (!loggedIn && !public.contains(loc)) return '/login';
      if (loggedIn && public.contains(loc)) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => OnboardingPage(settings: settings),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductDetailPage(
          productId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/checkout', builder: (context, state) => const CheckoutPage()),
      GoRoute(
        path: '/order-confirmation/:id',
        builder: (context, state) => OrderConfirmationPage(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (context, state) => OrderDetailPage(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(path: '/wishlist', builder: (context, state) => const WishlistPage()),
      GoRoute(path: '/profile/edit', builder: (context, state) => const EditProfilePage()),
      GoRoute(
        path: '/profile/addresses',
        builder: (context, state) => const AddressesPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (context, state) => const CatalogPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/categories',
                builder: (context, state) => const CategoriesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/cart', builder: (context, state) => const CartPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/orders', builder: (context, state) => const OrdersPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (context, state) => const ProfilePage()),
            ],
          ),
        ],
      ),
    ],
  );
}
