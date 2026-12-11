import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AdminApiException implements Exception {
  const AdminApiException({
    required this.statusCode,
    required this.message,
    this.code,
  });

  final int statusCode;
  final String message;
  final String? code;

  @override
  String toString() => message;
}

class AdminApiClient {
  AdminApiClient(
      this._client, {
        required Object? Function() readSessionKey,
        required Future<String?> Function(String? rejectedToken)
        readAccessToken,
      }) : _readSessionKey = readSessionKey,
        _readAccessToken = readAccessToken;

  final Object? Function() _readSessionKey;

  final Future<String?> Function(String? rejectedToken)
  _readAccessToken;

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://16.178.90.101/api/v1',
  );

  final http.Client _client;

  static const _timeout = Duration(seconds: 30);

  Future<Map<String, dynamic>> request(
      String method,
      String path, {
        Map<String, dynamic>? body,
        Map<String, String>? query,
        String? idempotencyKey,
        bool requiresAuth = true,
      }) async {
    final sessionKey =
    requiresAuth ? _readSessionKey() : null;

    void verifySession(String? token) {
      if (requiresAuth &&
          (sessionKey == null ||
              !identical(sessionKey, _readSessionKey()) ||
              token == null ||
              token.isEmpty)) {
        throw const AdminApiException(
          statusCode: 401,
          message: '관리자 로그인이 필요합니다.',
        );
      }
    }

    final accessToken = requiresAuth
        ? await _readAccessToken(null)
        : null;

    verifySession(accessToken);

    Future<Map<String, dynamic>> send(String? token) {
      return _requestOnce(
        method,
        path,
        body: body,
        query: query,
        idempotencyKey: idempotencyKey,
        accessToken: token,
      );
    }

    try {
      final response = await send(accessToken);
      verifySession(accessToken);
      return response;
    } on AdminApiException catch (error) {
      if (!requiresAuth ||
          error.statusCode != 401 ||
          !identical(sessionKey, _readSessionKey())) {
        rethrow;
      }

      final renewedToken =
      await _readAccessToken(accessToken);

      verifySession(renewedToken);

      if (kDebugMode) {
        debugPrint('[ADMIN AUTH RETRY] $method $path');
      }

      final response = await send(renewedToken);
      verifySession(renewedToken);
      return response;
    }
  }

  Future<Map<String, dynamic>> _requestOnce(
      String method,
      String path, {
        Map<String, dynamic>? body,
        Map<String, String>? query,
        String? idempotencyKey,
        required String? accessToken,
      }) async {
    final uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r"/$"), "")}$path',
    ).replace(queryParameters: query);

    final request = http.Request(method.toUpperCase(), uri);

    request.headers['Accept'] = 'application/json';

    if (idempotencyKey != null) {
      request.headers['Idempotency-Key'] = idempotencyKey;
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';

      request.body = jsonEncode(body);
    }

    if (accessToken != null && accessToken.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }

    final watch = Stopwatch()..start();

    if (kDebugMode) {
      debugPrint('========== ADMIN API REQUEST ==========');
      debugPrint('METHOD: $method');
      debugPrint('URL: $uri');
      debugPrint(
        'CONTENT-TYPE: ${request.headers['Content-Type']}',
      );
      debugPrint(
        'AUTHORIZATION: ${request.headers.containsKey('Authorization')
            ? 'Bearer [TOKEN EXISTS]'
            : 'NONE'}',
      );
      debugPrint('QUERY: $query');

      if (idempotencyKey != null) {
        debugPrint('IDEMPOTENCY KEY: $idempotencyKey');
      }

      if (body != null) {
        final safeBody = Map<String, dynamic>.from(body);

        for (final key in [
          'password',
          'accessToken',
          'refreshToken',
        ]) {
          if (safeBody.containsKey(key)) {
            safeBody[key] = '********';
          }
        }

        debugPrint('BODY: ${jsonEncode(safeBody)}');
      }

      debugPrint('=======================================');
    }

    try {
      final streamed = await _client.send(request).timeout(_timeout);

      final response = await http.Response.fromStream(
        streamed,
      ).timeout(_timeout);

      if (kDebugMode) {
        debugPrint('========== ADMIN API RESPONSE =========');
        debugPrint('METHOD: $method');
        debugPrint('URL: $uri');
        debugPrint('HTTP STATUS: ${response.statusCode}');
        debugPrint('ELAPSED: ${watch.elapsedMilliseconds}ms');
        debugPrint('TRACE ID: ${response.headers['x-trace-id']}');

        try {
          final responseBody = jsonDecode(
            utf8.decode(response.bodyBytes),
          );

          final safeResponse = _maskSensitiveData(responseBody);

          debugPrint(
            'BODY: ${const JsonEncoder.withIndent('  ').convert(safeResponse)}',
          );
        } catch (_) {
          debugPrint('BODY: [Non-JSON response]');
        }

        debugPrint('=======================================');
      }

      if (response.statusCode == 401) {
        throw const AdminApiException(
          statusCode: 401,
          message: '인증 정보가 올바르지 않거나 만료되었습니다.',
        );
      }

      if (response.statusCode == 403) {
        throw const AdminApiException(
          statusCode: 403,
          message: '관리자 접근 권한이 없습니다.',
        );
      }

      if (response.statusCode == 204) {
        return {'success': true, 'data': null};
      }

      Map<String, dynamic>? decoded;

      try {
        final value = jsonDecode(utf8.decode(response.bodyBytes));

        if (value is Map<String, dynamic>) {
          decoded = value;
        }
      } on FormatException {
        // JSON이 아닌 오류 응답도 HTTP 상태로 처리한다.
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded?['success'] == false) {
        final error = decoded?['error'];

        throw AdminApiException(
          statusCode: response.statusCode,
          code: error is Map ? error['code']?.toString() : null,
          message:
              '서버 요청에 실패했습니다. '
              '(HTTP ${response.statusCode})',
        );
      }

      if (decoded == null || decoded['success'] != true) {
        throw const FormatException('서버 응답 형식이 올바르지 않습니다.');
      }

      if (kDebugMode) {
        debugPrint(
          '[ADMIN API SUCCESS] $method ${uri.path} '
          'traceId=${decoded['traceId']}',
        );
      }

      return decoded;
    } on TimeoutException catch (error, stack) {
      if (kDebugMode) {
        debugPrint('[ADMIN API ERROR] $method $uri');
        debugPrint('TYPE: ${error.runtimeType}');
        debugPrint('MESSAGE: $error');
        debugPrintStack(stackTrace: stack);
      }

      throw const AdminApiException(
        statusCode: 0,
        message: '서버 응답 시간이 초과되었습니다.',
      );
    } on http.ClientException catch (error, stack) {
      if (kDebugMode) {
        debugPrint('[ADMIN API ERROR] $method $uri');
        debugPrint('TYPE: ${error.runtimeType}');
        debugPrint('MESSAGE: ${error.message}');
        debugPrint('ERROR URI: ${error.uri}');
        debugPrintStack(stackTrace: stack);
      }

      throw const AdminApiException(
        statusCode: 0,
        message: '서버에 연결할 수 없습니다.',
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('[ADMIN API ERROR] $method $uri');
        debugPrint('TYPE: ${error.runtimeType}');
        debugPrint('MESSAGE: $error');
        debugPrintStack(stackTrace: stack);
      }

      rethrow;
    } finally {
      watch.stop();
    }
  }

  Object? _maskSensitiveData(Object? value) {
    if (value is Map) {
      return value.map((key, item) {
        final normalizedKey = key.toString().toLowerCase();

        final sensitive = [
          'password',
          'accesstoken',
          'refreshtoken',
          'token',
          'authorization',
        ].contains(normalizedKey);

        return MapEntry(
          key,
          sensitive ? '********' : _maskSensitiveData(item),
        );
      });
    }

    if (value is List) {
      return value.map(_maskSensitiveData).toList();
    }

    return value;
  }

  void close() {
    _client.close();
  }
}
