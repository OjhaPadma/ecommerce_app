import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/data/repositories/local_auth_repository.dart';
import 'package:ecommerce_app/features/auth/domain/entities/user_entity.dart';
import 'package:ecommerce_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    SessionStore? session,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn(),
       _session = session ?? SessionStore();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final SessionStore _session;

  UserEntity _map(User user) => UserEntity(
    id: user.uid,
    email: user.email ?? '',
    displayName: user.displayName ?? user.email?.split('@').first ?? 'Shopper',
  );

  @override
  UserEntity? currentUser() {
    final user = _auth.currentUser;
    if (user == null) return null;
    _session.userId = user.uid;
    return _map(user);
  }

  @override
  Stream<UserEntity?> watchUser() {
    return _auth.authStateChanges().map((user) {
      if (user == null) {
        _session.userId = 'guest';
        return null;
      }
      _session.userId = user.uid;
      return _map(user);
    });
  }

  @override
  Future<Result<UserEntity>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return const FailureResult(AuthFailure());
      await _upsertProfile(_map(user));
      return Success(_map(user));
    } on FirebaseAuthException catch (error) {
      return FailureResult(AuthFailure(error.message ?? 'Sign in failed'));
    }
  }

  @override
  Future<Result<UserEntity>> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.updateDisplayName(displayName);
      await credential.user?.reload();
      final user = _auth.currentUser;
      if (user == null) return const FailureResult(AuthFailure());
      final entity = _map(user).copyWith(displayName: displayName);
      await _upsertProfile(entity);
      return Success(entity);
    } on FirebaseAuthException catch (error) {
      return FailureResult(AuthFailure(error.message ?? 'Sign up failed'));
    }
  }

  @override
  Future<Result<UserEntity>> signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return const FailureResult(AuthFailure('Google sign-in cancelled'));
      }
      final googleAuth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );
      final result = await _auth.signInWithCredential(credential);
      final user = result.user;
      if (user == null) return const FailureResult(AuthFailure());
      await _upsertProfile(_map(user));
      return Success(_map(user));
    } on FirebaseAuthException catch (error) {
      return FailureResult(AuthFailure(error.message ?? 'Google sign-in failed'));
    } catch (error) {
      return FailureResult(AuthFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const Success(null);
    } on FirebaseAuthException catch (error) {
      return FailureResult(AuthFailure(error.message ?? 'Reset failed'));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    _session.userId = 'guest';
    return const Success(null);
  }

  @override
  Future<Result<void>> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) return const FailureResult(AuthFailure('Not signed in'));
    await user.updateDisplayName(displayName);
    await _upsertProfile(_map(user).copyWith(displayName: displayName));
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return const FailureResult(AuthFailure('Not signed in'));
    await _firestore.collection('users').doc(user.uid).delete();
    await user.delete();
    return const Success(null);
  }

  Future<void> _upsertProfile(UserEntity user) async {
    _session.userId = user.id;
    await _firestore.collection('users').doc(user.id).set({
      ...user.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
