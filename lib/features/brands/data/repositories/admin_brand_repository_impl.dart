import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/brands/data/models/admin_brand_model.dart';
import 'package:deux_lapins_manager/features/brands/domain/models/admin_managed_brand.dart';
import 'package:deux_lapins_manager/features/brands/domain/repositories/admin_brand_repository.dart';

class AdminBrandRepositoryImpl
    implements AdminBrandRepository {
  AdminBrandRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/brands';

  @override
  Future<List<AdminManagedBrand>> fetchAll() async {
    final response = await _client.request(
      'GET',
      _path,
    );

    final data = response['data'];

    if (data is! List) {
      throw const FormatException(
        '브랜드 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    final brands = <AdminManagedBrand>[];
    final ids = <int>{};

    for (final item in data) {
      if (item is! Map) {
        throw const FormatException(
          '브랜드 항목 형식이 올바르지 않습니다.',
        );
      }

      final brand = AdminBrandModel.fromJson(
        Map<String, dynamic>.from(item),
      );

      if (!ids.add(brand.id)) {
        throw const FormatException(
          '브랜드 목록에 중복 ID가 존재합니다.',
        );
      }

      brands.add(brand);
    }

    return brands;
  }

  @override
  Future<AdminManagedBrand> save({
    int? id,
    required String name,
    required String slug,
  }) async {
    if (id != null && id <= 0) {
      throw const FormatException(
        '올바르지 않은 브랜드 ID입니다.',
      );
    }

    final response = await _client.request(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: AdminBrandModel.toJson(
        name: name,
        slug: slug,
      ),
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '브랜드 저장 응답 형식이 올바르지 않습니다.',
      );
    }

    final saved = AdminBrandModel.fromJson(data);

    if (id != null && saved.id != id) {
      throw const FormatException(
        '저장된 브랜드 ID가 요청값과 일치하지 않습니다.',
      );
    }

    return saved;
  }
}