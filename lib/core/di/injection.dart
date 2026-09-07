import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/core/network/dio_client.dart';
import 'package:ecommerce_app/core/network/network_info.dart';
import 'package:ecommerce_app/core/notifications/push_notification_service.dart';
import 'package:ecommerce_app/core/storage/settings_store.dart';
import 'package:ecommerce_app/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:ecommerce_app/features/auth/data/repositories/local_auth_repository.dart';
import 'package:ecommerce_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_app/features/auth/domain/use_cases/auth_use_cases.dart';
import 'package:ecommerce_app/features/cart/data/repositories/firebase_commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/data/repositories/local_commerce_repositories.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/features/catalog/data/datasources/product_local_data_source.dart';
import 'package:ecommerce_app/features/catalog/data/datasources/product_remote_data_source.dart';
import 'package:ecommerce_app/features/catalog/data/repositories/product_repository_impl.dart';
import 'package:ecommerce_app/features/catalog/domain/repositories/product_repository.dart';
import 'package:ecommerce_app/features/catalog/domain/use_cases/catalog_use_cases.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies({bool? useFirebase}) async {
  final firebase = useFirebase ?? AppConfig.useFirebase;
  final session = SessionStore();

  getIt.registerSingleton<SessionStore>(session);
  getIt.registerLazySingleton<Dio>(DioClient.create);
  getIt.registerLazySingleton<NetworkInfo>(NetworkInfoImpl.new);
  getIt.registerLazySingleton<SettingsStore>(SettingsStore.new);
  getIt.registerLazySingleton<PushNotificationService>(
    PushNotificationService.new,
  );

  getIt.registerLazySingleton<ProductRemoteDataSource>(
    () => ProductRemoteDataSource(getIt()),
  );
  getIt.registerLazySingleton<ProductLocalDataSource>(
    ProductLocalDataSource.new,
  );
  getIt.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(
      remote: getIt(),
      local: getIt(),
      networkInfo: getIt(),
    ),
  );
  getIt.registerLazySingleton(() => GetProductsPage(getIt()));
  getIt.registerLazySingleton(() => GetProductDetail(getIt()));
  getIt.registerLazySingleton(() => GetCategories(getIt()));
  getIt.registerLazySingleton(() => GetRelatedProducts(getIt()));

  final localCart = LocalCartRepository(session: session);
  final localWishlist = LocalWishlistRepository(session: session);
  final localOrders = LocalOrderRepository(session: session);
  final localAddresses = LocalAddressRepository(session: session);

  if (firebase) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
    getIt.registerLazySingleton<AuthRepository>(
      () => FirebaseAuthRepository(session: session),
    );
    getIt.registerLazySingleton<CartRepository>(
      () => FirebaseCartRepository(
        session: session,
        localFallback: localCart,
      ),
    );
    getIt.registerLazySingleton<WishlistRepository>(
      () => FirebaseWishlistRepository(
        session: session,
        localFallback: localWishlist,
      ),
    );
    getIt.registerLazySingleton<OrderRepository>(
      () => FirebaseOrderRepository(session: session),
    );
    getIt.registerLazySingleton<AddressRepository>(
      () => FirebaseAddressRepository(session: session),
    );
    getIt.registerLazySingleton<PaymentRepository>(StripePaymentRepository.new);
  } else {
    getIt.registerLazySingleton<AuthRepository>(
      () => LocalAuthRepository(session: session),
    );
    getIt.registerLazySingleton<CartRepository>(() => localCart);
    getIt.registerLazySingleton<WishlistRepository>(() => localWishlist);
    getIt.registerLazySingleton<OrderRepository>(() => localOrders);
    getIt.registerLazySingleton<AddressRepository>(() => localAddresses);
    getIt.registerLazySingleton<PaymentRepository>(DemoPaymentRepository.new);
  }

  getIt.registerLazySingleton(() => SignIn(getIt()));
  getIt.registerLazySingleton(() => SignUp(getIt()));
  getIt.registerLazySingleton(() => SignOut(getIt()));
  getIt.registerLazySingleton(() => WatchAuth(getIt()));
  getIt.registerLazySingleton(() => SignInWithGoogle(getIt()));
  getIt.registerLazySingleton(() => SendPasswordReset(getIt()));
}

Future<void> resetDependencies() async {
  await getIt.reset();
}
