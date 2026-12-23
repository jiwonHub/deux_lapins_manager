import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/claims/data/models/admin_claim_model.dart';
import 'package:deux_lapins_manager/features/claims/domain/models/admin_claim.dart';
import 'package:deux_lapins_manager/features/claims/domain/repositories/admin_claim_repository.dart';

class AdminClaimRepositoryImpl implements AdminClaimRepository {
  AdminClaimRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/claims';
  static const _pageSize = 100;

  @override
  Future<List<AdminClaim>> fetchAll() async {
    final claims = <AdminClaim>[];
    final loadedIds = <String>{};

    for (var page = 0; ; page++) {
      final response = await _client.request(
        'GET',
        _path,
        query: {
          'page': '$page',
          'size': '$_pageSize',
        },
      );

      final data = response['data'];

      if (data is! List) {
        throw const FormatException(
          '클레임 목록 응답 형식이 올바르지 않습니다.',
        );
      }

      for (final item in data) {
        final claim = AdminClaimModel.fromJson(
          Map<String, dynamic>.from(item as Map),
        );

        if (!loadedIds.add(claim.id)) {
          throw const FormatException(
            '클레임 목록에 중복 데이터가 있습니다.',
          );
        }

        claims.add(claim);
      }

      final meta = response['meta'];
      final totalPages = meta is Map ? meta['totalPages'] : null;

      if (data.isEmpty ||
          (totalPages is int
              ? page + 1 >= totalPages
              : data.length < _pageSize)) {
        break;
      }
    }

    claims.sort(
          (a, b) => b.requestedAt.compareTo(a.requestedAt),
    );

    return claims;
  }

  @override
  Future<AdminClaim> update({
    required AdminClaim previous,
    required AdminClaim claim,
  }) async {
    final id = int.tryParse(claim.id);

    if (id == null || id <= 0 || previous.id != claim.id) {
      throw const FormatException(
        '올바르지 않은 클레임 ID입니다.',
      );
    }

    final body = AdminClaimModel.toUpdateJson(
      previous: previous,
      claim: claim,
    );

    if (body.isEmpty) return previous;

    final response = await _client.request(
      'PATCH',
      '$_path/$id',
      body: body,
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '클레임 처리 응답 형식이 올바르지 않습니다.',
      );
    }

    final updated = AdminClaimModel.fromJson(data);

    if (updated.id != claim.id) {
      throw const FormatException(
        '처리된 클레임 ID가 일치하지 않습니다.',
      );
    }

    return updated;
  }
}