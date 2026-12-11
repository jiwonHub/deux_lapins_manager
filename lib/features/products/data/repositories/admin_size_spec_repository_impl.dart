import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/products/data/models/admin_size_spec_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_size_spec_repository.dart';

class AdminSizeSpecRepositoryImpl
    implements AdminSizeSpecRepository {
  AdminSizeSpecRepositoryImpl(this._client);

  final AdminApiClient _client;

  String _path(String productId) {
    final id = int.tryParse(productId);

    if (id == null || id <= 0) {
      throw const FormatException(
        '올바르지 않은 상품 ID입니다.',
      );
    }

    return '/admin/products/$id/size-specs';
  }

  List<AdminSizeSpec> _parse(
      Map<String, dynamic> response,
      ) {
    final data = response['data'];

    if (data is! List) {
      throw const FormatException(
        '실측표 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    final specs = <AdminSizeSpec>[];
    final keys = <(String, String)>{};

    for (final item in data) {
      if (item is! Map) {
        throw const FormatException(
          '실측표 항목 형식이 올바르지 않습니다.',
        );
      }

      final spec = AdminSizeSpecModel.fromJson(
        Map<String, dynamic>.from(item),
      );

      final key = (
      spec.sizeName.trim().toLowerCase(),
      spec.specName.trim().toLowerCase(),
      );

      if (!keys.add(key)) {
        throw const FormatException(
          '서버 실측표에 중복된 측정 항목이 존재합니다.',
        );
      }

      specs.add(spec);
    }

    return specs;
  }

  @override
  Future<List<AdminSizeSpec>> fetchAll(
      String productId,
      ) async {
    final response = await _client.request(
      'GET',
      _path(productId),
    );

    return _parse(response);
  }

  @override
  Future<List<AdminSizeSpec>> replaceAll({
    required String productId,
    required List<AdminSizeSpec> specs,
  }) async {
    final response = await _client.request(
      'PUT',
      _path(productId),
      body: {
        'specs': specs
            .map(AdminSizeSpecModel.toJson)
            .toList(),
      },
    );

    return _parse(response);
  }
}