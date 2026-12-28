import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PushNotificationService {
  PushNotificationService();

  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;

  Future<void> init() async {
    if (kIsWeb) return;
    const android = AndroidInitializationSettings('ic_launcher_foreground');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _ready = true;
  }

  Future<void> showOrderUpdate({
    required String orderId,
    required String status,
  }) async {
    if (!_ready) return;
    // Android 13+ shows nothing until the user agrees; iOS asks during init().
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin.show(
      orderId.hashCode,
      'Order update',
      'Order #${orderId.substring(0, 8)} is now $status',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'orders',
          'Order updates',
          importance: Importance.defaultImportance,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> initFirebaseMessaging() async {
    if (!AppConfig.useFirebase) return;
    try {
      // Imported lazily via firebase_messaging in a dedicated caller.
    } catch (_) {}
  }
}
