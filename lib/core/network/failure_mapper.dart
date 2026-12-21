import 'package:dio/dio.dart';
import 'package:ecommerce_app/core/error/exceptions.dart';
import 'package:ecommerce_app/core/error/failures.dart';

Failure mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const NetworkFailure();
    case DioExceptionType.badResponse:
      return ServerFailure(
        error.response?.statusMessage ?? 'Server error (${error.response?.statusCode})',
      );
    case DioExceptionType.cancel:
      return const ServerFailure('Request cancelled');
    case DioExceptionType.badCertificate:
      return const ServerFailure('Bad certificate');
    case DioExceptionType.unknown:
      return NetworkFailure(error.message ?? 'Unknown network error');
    case DioExceptionType.transformTimeout:
      return const NetworkFailure();
  }
}

Failure mapException(Object error) {
  if (error is DioException) return mapDioException(error);
  if (error is NetworkException) return NetworkFailure(error.message);
  if (error is ServerException) return ServerFailure(error.message);
  if (error is CacheException) return CacheFailure(error.message);
  if (error is AuthException) return AuthFailure(error.message);
  return ServerFailure(error.toString());
}
