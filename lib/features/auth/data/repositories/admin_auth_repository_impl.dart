import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/auth/domain/models/admin_session.dart';
import 'package:deux_lapins_manager/features/auth/domain/repositories/admin_auth_repository.dart';
import 'package:flutter/foundation.dart';

class AdminAuthRepositoryImpl implements AdminAuthRepository {
  AdminAuthRepositoryImpl(this._client);

  final AdminApiClient _client;

  @override
  Future<AdminSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.request(
      'POST',
      '/admin/auth/login',
      requiresAuth: false,
      body: {'email': email.trim(), 'password': password},
    );

    return _parseSession(response);
  }

  AdminSession _parseSession(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('관리자 인증 응답이 올바르지 않습니다.');
    }

    final accessToken = data['accessToken'];
    final refreshToken = data['refreshToken'];
    final expiresIn = data['expiresIn'];
    final name = data['name'];

    if (accessToken is! String ||
        accessToken.trim().isEmpty ||
        refreshToken is! String ||
        refreshToken.trim().isEmpty ||
        expiresIn is! int ||
        expiresIn <= 0 ||
        name is! String) {
      throw const FormatException('관리자 인증 정보가 누락되었습니다.');
    }

    if (kDebugMode) {
      debugPrint('========== ADMIN AUTH SUCCESS =========');
      debugPrint('ADMIN NAME: $name');
      debugPrint('TOKEN ISSUED: ${accessToken.isNotEmpty}');
      debugPrint('TOKEN LENGTH: ${accessToken.length}');
      debugPrint('EXPIRES IN: $expiresIn seconds');
      debugPrint('=======================================');
    }

    return AdminSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      name: name,
      expiresAt: DateTime.now().add(
        Duration(seconds: expiresIn),
      ),
    );
  }

  @override
  Future<AdminSession> refresh(String refreshToken) async {
    final response = await _client.request(
      'POST',
      '/admin/auth/refresh',
      requiresAuth: false,
      body: {'refreshToken': refreshToken},
    );

    return _parseSession(response);
  }

  @override
  Future<void> logout(String refreshToken) async {
    await _client.request(
      'POST',
      '/admin/auth/logout',
      requiresAuth: false,
      body: {'refreshToken': refreshToken},
    );
  }
}