import 'package:dio/dio.dart';
import 'package:ecommerce_app/core/error/exceptions.dart';
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/network/failure_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps connection errors to NetworkFailure', () {
    final failure = mapDioException(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    expect(failure, isA<NetworkFailure>());
  });

  test('maps bad responses to ServerFailure', () {
    final failure = mapDioException(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 500,
          statusMessage: 'Oops',
        ),
      ),
    );
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Oops');
  });

  test('maps typed exceptions', () {
    expect(mapException(const CacheException('x')), isA<CacheFailure>());
    expect(mapException(const AuthException('x')), isA<AuthFailure>());
  });
}
