import 'package:deux_lapins_manager/features/auth/domain/models/admin_session.dart';

abstract interface class AdminAuthRepository {
  Future<AdminSession> login({
    required String email,
    required String password,
  });

  Future<AdminSession> refresh(String refreshToken);

  Future<void> logout(String refreshToken);
}
