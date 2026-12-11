import 'package:deux_lapins_manager/shared/domain/repositories/media_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class FirebaseMediaAuthRepository implements MediaAuthRepository {
  FirebaseMediaAuthRepository(this._auth);

  final FirebaseAuth _auth;

  Future<void> _pending = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() action) {
    final result = _pending.then((_) => action());

    _pending = result.then<void>(
          (_) {},
      onError: (Object error, StackTrace stack) {},
    );

    return result;
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) {
    return _enqueue(() async {
      try {
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );

        if (kDebugMode) {
          debugPrint('[FIREBASE AUTH SUCCESS]');
        }
      } on FirebaseAuthException catch (error) {
        if (kDebugMode) {
          debugPrint('[FIREBASE AUTH ERROR] ${error.code}');
        }

        throw StateError(
          'Firebase 관리자 인증에 실패했습니다: ${error.code}',
        );
      }
    });
  }

  @override
  Future<void> signOut() {
    return _enqueue(() async {
      await _auth.signOut();

      if (kDebugMode) {
        debugPrint('[FIREBASE AUTH SIGN OUT]');
      }
    });
  }
}