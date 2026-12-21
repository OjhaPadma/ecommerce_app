import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/storage/hive_boxes.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/domain/entities/user_entity.dart';
import 'package:ecommerce_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class SessionStore {
  String userId = 'guest';
}

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository({
    Box<dynamic>? usersBox,
    Box<dynamic>? sessionBox,
    SessionStore? session,
  }) : _users = usersBox ?? Hive.box<dynamic>(HiveBoxes.users),
       _session = sessionBox ?? Hive.box<dynamic>(HiveBoxes.session),
       _sessionStore = session ?? SessionStore();

  final Box<dynamic> _users;
  final Box<dynamic> _session;
  final SessionStore _sessionStore;
  final _controller = StreamController<UserEntity?>.broadcast();

  static String hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  @override
  UserEntity? currentUser() {
    final raw = _session.get('user');
    if (raw is! Map) return null;
    final user = UserEntity.fromMap(Map<String, dynamic>.from(raw));
    _sessionStore.userId = user.id;
    return user;
  }

  @override
  Stream<UserEntity?> watchUser() async* {
    yield currentUser();
    yield* _controller.stream;
  }

  @override
  Future<Result<UserEntity>> signIn({
    required String email,
    required String password,
  }) async {
    final raw = _users.get(email.trim().toLowerCase());
    if (raw is! Map) {
      return const FailureResult(AuthFailure('Invalid email or password'));
    }
    final map = Map<String, dynamic>.from(raw);
    if (map['passwordHash'] != hashPassword(password)) {
      return const FailureResult(AuthFailure('Invalid email or password'));
    }
    final user = UserEntity.fromMap(map);
    await _persistSession(user);
    return Success(user);
  }

  @override
  Future<Result<UserEntity>> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      return const FailureResult(AuthFailure('An account already exists for that email'));
    }
    final user = UserEntity(
      id: const Uuid().v4(),
      email: key,
      displayName: displayName.trim(),
    );
    await _users.put(key, {...user.toMap(), 'passwordHash': hashPassword(password)});
    await _persistSession(user);
    return Success(user);
  }

  @override
  Future<Result<UserEntity>> signInWithGoogle() async {
    return const FailureResult(
      AuthFailure(
        'Google Sign-In needs Firebase. Run with --dart-define=USE_FIREBASE=true after flutterfire configure.',
      ),
    );
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    final exists = _users.containsKey(email.trim().toLowerCase());
    if (!exists) {
      return const Success(null);
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> signOut() async {
    await _session.delete('user');
    _sessionStore.userId = 'guest';
    _controller.add(null);
    return const Success(null);
  }

  @override
  Future<Result<void>> updateDisplayName(String displayName) async {
    final user = currentUser();
    if (user == null) return const FailureResult(AuthFailure('Not signed in'));
    final updated = user.copyWith(displayName: displayName);
    final raw = Map<String, dynamic>.from(_users.get(user.email) as Map);
    raw['displayName'] = displayName;
    await _users.put(user.email, raw);
    await _persistSession(updated);
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    final user = currentUser();
    if (user == null) return const FailureResult(AuthFailure('Not signed in'));
    await _users.delete(user.email);
    return signOut();
  }

  Future<void> _persistSession(UserEntity user) async {
    _sessionStore.userId = user.id;
    await _session.put('user', user.toMap());
    _controller.add(user);
  }
}
