import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/domain/entities/user_entity.dart';

abstract class AuthRepository {
  Stream<UserEntity?> watchUser();
  UserEntity? currentUser();
  Future<Result<UserEntity>> signIn({
    required String email,
    required String password,
  });
  Future<Result<UserEntity>> signUp({
    required String email,
    required String password,
    required String displayName,
  });
  Future<Result<UserEntity>> signInWithGoogle();
  Future<Result<void>> sendPasswordReset(String email);
  Future<Result<void>> signOut();
  Future<Result<void>> updateDisplayName(String displayName);
  Future<Result<void>> deleteAccount();
}
