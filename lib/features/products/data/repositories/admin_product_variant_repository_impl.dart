import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/products/data/models/admin_product_variant_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_variant_repository.dart';

class AdminProductVariantRepositoryImpl
    implements AdminProductVariantRepository {
  AdminProductVariantRepositoryImpl(this._client);

  final AdminApiClient _client;

  String _path(String productId) {
    final id = int.tryParse(productId);

    if (id == null || id <= 0) {
      throw const FormatException('올바르지 않은 상품 ID입니다.');
    }

    return '/admin/products/$id/variants';
  }

  @override
  Future<List<AdminProductVariant>> fetchAll(
      String productId,
      ) async {
    final response = await _client.request(
      'GET',
      _path(productId),
    );

    final data = response['data'];

    if (data is! List) {
      throw const FormatException(
        '상품 옵션 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    return data.map((item) {
      return AdminProductVariantModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  @override
  Future<AdminProductVariant> save({
    required String productId,
    required AdminProductVariant variant,
  }) async {
    final path = _path(productId);
    final variantId = variant.id;

    final response = await _client.request(
      variantId == null ? 'POST' : 'PUT',
      variantId == null ? path : '$path/$variantId',
      body: AdminProductVariantModel.toJson(variant),
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '상품 옵션 저장 응답 형식이 올바르지 않습니다.',
      );
    }

    final saved = AdminProductVariantModel.fromJson(data);

    if (variantId != null && saved.id != variantId) {
      throw const FormatException(
        '저장 결과의 옵션 ID가 일치하지 않습니다.',
      );
    }

    return saved;
  }
}