import 'package:dio/dio.dart';
import 'package:ecommerce_app/core/error/exceptions.dart';
import 'package:ecommerce_app/features/catalog/data/models/product_model.dart';
import 'package:ecommerce_app/features/catalog/domain/entities/product.dart';

class ProductRemoteDataSource {
  ProductRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<Product>> fetchAll() async {
    try {
      final response = await _dio.get<dynamic>('/products');
      final data = response.data as List<dynamic>;
      return data
          .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } on DioException catch (error) {
      throw ServerException(error.message ?? 'Failed to load products');
    }
  }

  Future<Product> fetchById(int id) async {
    try {
      final response = await _dio.get<dynamic>('/products/$id');
      final data = response.data;
      if (data is! Map) throw const ServerException('Product not found');
      return ProductModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      throw ServerException(error.message ?? 'Failed to load product');
    }
  }

  Future<List<String>> fetchCategories() async {
    try {
      final response = await _dio.get<dynamic>('/products/categories');
      return (response.data as List<dynamic>).map((item) => item.toString()).toList();
    } on DioException catch (error) {
      throw ServerException(error.message ?? 'Failed to load categories');
    }
  }
}
