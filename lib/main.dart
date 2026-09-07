import 'package:ecommerce_app/app.dart';
import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/notifications/push_notification_service.dart';
import 'package:ecommerce_app/core/storage/hive_boxes.dart';
import 'package:ecommerce_app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.useFirebase) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  await Hive.initFlutter();
  await Future.wait([
    Hive.openBox<dynamic>(HiveBoxes.settings),
    Hive.openBox<dynamic>(HiveBoxes.users),
    Hive.openBox<dynamic>(HiveBoxes.session),
    Hive.openBox<dynamic>(HiveBoxes.products),
    Hive.openBox<dynamic>(HiveBoxes.cart),
    Hive.openBox<dynamic>(HiveBoxes.wishlist),
    Hive.openBox<dynamic>(HiveBoxes.orders),
    Hive.openBox<dynamic>(HiveBoxes.addresses),
    Hive.openBox<dynamic>(HiveBoxes.promos),
  ]);
  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: kIsWeb
        ? HydratedStorageDirectory.web
        : HydratedStorageDirectory(
            (await getApplicationDocumentsDirectory()).path,
          ),
  );
  await configureDependencies();
  await getIt<PushNotificationService>().init();
  runApp(const ShopSphereApp());
}
