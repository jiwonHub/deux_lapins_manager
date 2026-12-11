import 'dart:async';

import 'package:deux_lapins_manager/app/di/media_providers.dart';
import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/auth/domain/models/admin_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminAuthState {
  const AdminAuthState({this.session, this.loading = false, this.errorMessage});

  final AdminSession? session;
  final bool loading;
  final String? errorMessage;

  bool get isAuthenticated => session != null && !session!.isExpired;
}

final adminAuthViewModelProvider =
    NotifierProvider<AdminAuthViewModel, AdminAuthState>(
      AdminAuthViewModel.new,
    );

class AdminAuthViewModel extends Notifier<AdminAuthState> {
  Timer? _expiryTimer;

  Future<String?>? _refreshing;

  int _authVersion = 0;

  @override
  AdminAuthState build() {
    ref.onDispose(() {
      _authVersion++;
      _expiryTimer?.cancel();
    });

    return const AdminAuthState();
  }

  Future<void> login({required String email, required String password}) async {
    if (state.loading || state.isAuthenticated) {
      return;
    }

    final version = ++_authVersion;

    state = const AdminAuthState(loading: true);

    try {
      final mediaAuth = ref.read(mediaAuthRepositoryProvider);

      final session = await ref
          .read(adminAuthRepositoryProvider)
          .login(email: email, password: password);

      if (version != _authVersion) return;

      // Firebase Storage 활성화 이후 미디어 인증을 다시 연결한다.
      final remaining = session.expiresAt.difference(DateTime.now());

      if (remaining <= Duration.zero) {
        await mediaAuth.signOut();

        if (version != _authVersion) return;

        state = const AdminAuthState(errorMessage: '인증 토큰이 만료되었습니다.');
        return;
      }

      state = AdminAuthState(session: session);

      _scheduleRefresh(session);
    } on AdminApiException catch (error) {
      if (version != _authVersion) return;

      state = AdminAuthState(
        errorMessage: error.statusCode == 401
            ? '이메일 또는 비밀번호를 확인해주세요.'
            : error.message,
      );
    } on StateError catch (error) {
      if (version != _authVersion) return;

      state = AdminAuthState(
        errorMessage: error.message,
      );
    } catch (error, stack) {
      if (version != _authVersion) return;

      if (kDebugMode) {
        debugPrint('[ADMIN AUTH ERROR] ${error.runtimeType}');
        debugPrintStack(stackTrace: stack);
      }

      state = const AdminAuthState(errorMessage: '관리자 로그인에 실패했습니다.');
    }
  }

  void _scheduleRefresh(AdminSession session) {
    _expiryTimer?.cancel();

    final remaining = session.expiresAt
        .difference(DateTime.now()) -
        const Duration(seconds: 60);

    _expiryTimer = Timer(
      remaining.isNegative ? Duration.zero : remaining,
          () {
        if (identical(state.session, session)) {
          unawaited(ensureAccessToken());
        }
      },
    );
  }

  Future<String?> ensureAccessToken({
    String? rejectedToken,
  }) {
    final session = state.session;

    if (session == null) {
      return Future.value(null);
    }

    if (session.isExpired) {
      logout(expired: true);
      return Future.value(null);
    }

    final pending = _refreshing;

    if (pending != null) {
      return pending;
    }

    final requiresRefresh = session.needsRefresh ||
        rejectedToken == session.accessToken;

    if (!requiresRefresh) {
      return Future.value(session.accessToken);
    }

    late final Future<String?> operation;

    operation = _refreshSession(session).whenComplete(() {
      if (identical(_refreshing, operation)) {
        _refreshing = null;
      }
    });

    _refreshing = operation;

    return operation;
  }

  Future<String?> _refreshSession(
      AdminSession session,
      ) async {
    final version = _authVersion;
    final repository = ref.read(adminAuthRepositoryProvider);

    try {
      if (kDebugMode) {
        debugPrint('[ADMIN REFRESH] START');
      }

      final renewed = await repository.refresh(
        session.refreshToken,
      );

      if (version != _authVersion ||
          !identical(state.session, session)) {
        try {
          await repository.logout(renewed.refreshToken);
        } catch (_) {
          // 이미 종료된 세션은 복구하지 않는다.
        }

        return null;
      }

      session.updateTokens(renewed);

      _scheduleRefresh(session);

      if (kDebugMode) {
        debugPrint('[ADMIN REFRESH] SUCCESS');
        debugPrint(
          '[ADMIN REFRESH] EXPIRES AT: ${session.expiresAt}',
        );
      }

      return session.accessToken;
    } catch (error) {
      if (version == _authVersion &&
          identical(state.session, session)) {
        if (kDebugMode) {
          debugPrint(
            '[ADMIN REFRESH] FAILED: ${error.runtimeType}',
          );
        }

        logout(expired: true);
      }

      return null;
    }
  }

  void logout({bool expired = false}) {
    final session = state.session;
    final wasRefreshing = _refreshing != null;

    _authVersion++;

    _expiryTimer?.cancel();
    _expiryTimer = null;
    _refreshing = null;

    if (session != null && !wasRefreshing) {
      final repository = ref.read(adminAuthRepositoryProvider);

      unawaited(
        repository.logout(session.refreshToken).catchError(
              (Object error, StackTrace stack) {
            if (kDebugMode) {
              debugPrint(
                '[ADMIN LOGOUT ERROR] ${error.runtimeType}',
              );
            }
          },
        ),
      );
    }

    final mediaAuth = ref.read(mediaAuthRepositoryProvider);

    unawaited(
      mediaAuth.signOut().catchError(
            (Object error, StackTrace stack) {
          if (kDebugMode) {
            debugPrint('[FIREBASE SIGN OUT ERROR] $error');
            debugPrintStack(stackTrace: stack);
          }
        },
      ),
    );

    state = AdminAuthState(
      errorMessage: expired ? '로그인 세션이 만료되었습니다. 다시 로그인해주세요.' : null,
    );
  }
}
