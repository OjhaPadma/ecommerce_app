import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/network/network_info.dart';
import 'package:ecommerce_app/core/notifications/push_notification_service.dart';
import 'package:ecommerce_app/core/offline/connectivity_cubit.dart';
import 'package:ecommerce_app/core/offline/locale_cubit.dart';
import 'package:ecommerce_app/core/routing/app_router.dart';
import 'package:ecommerce_app/core/theme/app_theme.dart';
import 'package:ecommerce_app/core/theme/theme_cubit.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/presentation/cubit/commerce_cubits.dart';
import 'package:ecommerce_app/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

class ShopSphereApp extends StatefulWidget {
  const ShopSphereApp({super.key});

  @override
  State<ShopSphereApp> createState() => _ShopSphereAppState();
}

class _ShopSphereAppState extends State<ShopSphereApp> {
  late final AuthBloc _authBloc;
  late final CatalogBloc _catalogBloc;
  late final CartCubit _cartCubit;
  late final WishlistCubit _wishlistCubit;
  late final OrdersCubit _ordersCubit;
  late final ThemeCubit _themeCubit;
  late final LocaleCubit _localeCubit;
  late final ConnectivityCubit _connectivityCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(
      signIn: getIt(),
      signUp: getIt(),
      signOut: getIt(),
      watchAuth: getIt(),
      signInWithGoogle: getIt(),
      sendPasswordReset: getIt(),
    )..add(const AuthStarted());
    _catalogBloc = CatalogBloc(
      getProductsPage: getIt(),
      getCategories: getIt(),
    )..add(const CatalogStarted());
    _cartCubit = CartCubit(getIt<CartRepository>());
    _wishlistCubit = WishlistCubit(getIt<WishlistRepository>());
    _ordersCubit = OrdersCubit(getIt<OrderRepository>());
    _themeCubit = ThemeCubit();
    _localeCubit = LocaleCubit();
    _connectivityCubit = ConnectivityCubit(getIt<NetworkInfo>());
    _router = createRouter(_authBloc);
    _authBloc.stream.listen((state) {
      if (state.isAuthenticated) {
        _cartCubit.mergeOnLogin();
        _wishlistCubit.reload();
        _ordersCubit.reload();
      }
    });
  }

  @override
  void dispose() {
    _authBloc.close();
    _catalogBloc.close();
    _cartCubit.close();
    _wishlistCubit.close();
    _ordersCubit.close();
    _themeCubit.close();
    _localeCubit.close();
    _connectivityCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router;
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _catalogBloc),
        BlocProvider.value(value: _cartCubit),
        BlocProvider.value(value: _wishlistCubit),
        BlocProvider.value(value: _ordersCubit),
        BlocProvider.value(value: _themeCubit),
        BlocProvider.value(value: _localeCubit),
        BlocProvider.value(value: _connectivityCubit),
        RepositoryProvider.value(value: getIt<PushNotificationService>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, String>(
            builder: (context, locale) {
              return MaterialApp.router(
                title: 'ShopSphere',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: themeMode,
                locale: Locale(locale),
                routerConfig: router,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
              );
            },
          );
        },
      ),
    );
  }
}
