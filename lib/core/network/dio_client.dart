import 'package:dio/dio.dart';
import 'package:ecommerce_app/core/config/app_config.dart';
import 'package:ecommerce_app/core/network/interceptors/logging_interceptor.dart';
import 'package:ecommerce_app/core/network/interceptors/retry_interceptor.dart';
import 'package:injectable/injectable.dart';

@module
abstract class NetworkModule {
  @lazySingleton
  Dio dio() => DioClient.create();
}

class DioClient {
  static Dio create({String? baseUrl}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? AppConfig.fakeStoreBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 12),
        headers: const {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.addAll([
      RetryInterceptor(dio: dio),
      AppLogInterceptor(),
    ]);
    return dio;
  }
}
