import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/inventory/data/models/inventory_row_model.dart';
import 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';
import 'package:deux_lapins_manager/features/inventory/domain/repositories/admin_inventory_repository.dart';

class AdminInventoryRepositoryImpl
    implements AdminInventoryRepository {
  AdminInventoryRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _pageSize = 100;

  @override
  Future<List<InventoryRow>> fetchAll() async {
    final rows = <InventoryRow>[];
    final productIds = <int>{};

    for (var page = 0; ; page++) {
      final response = await _client.request(
        'GET',
        '/admin/products',
        query: {
          'page': '$page',
          'size': '$_pageSize',
        },
      );

      final products = response['data'];

      if (products is! List) {
        throw const FormatException(
          '상품 목록 응답 형식이 올바르지 않습니다.',
        );
      }

      for (final item in products) {
        final product =
        Map<String, dynamic>.from(item as Map);

        final productId = product['id'] as int;

        if (!productIds.add(productId)) {
          throw const FormatException(
            '상품 목록에 중복 데이터가 있습니다.',
          );
        }

        final variantResponse = await _client.request(
          'GET',
          '/admin/products/$productId/variants',
        );

        final variants = variantResponse['data'];

        if (variants is! List) {
          throw const FormatException(
            '상품 옵션 응답 형식이 올바르지 않습니다.',
          );
        }

        for (final variant in variants) {
          rows.add(
            InventoryRowModel.fromJson(
              productId: '$productId',
              productName: product['name'] as String,
              sku: product['productCode'] as String,
              line: product['line'] as String?,
              json: Map<String, dynamic>.from(
                variant as Map,
              ),
            ),
          );
        }
      }

      final meta = response['meta'];
      final totalPages =
      meta is Map ? meta['totalPages'] : null;

      if (products.isEmpty ||
          (totalPages is int
              ? page + 1 >= totalPages
              : products.length < _pageSize)) {
        break;
      }
    }

    return rows;
  }

  @override
  Future<InventoryRow> adjust({
    required InventoryRow row,
    required String movementType,
    required int quantityDelta,
    required String idempotencyKey,
    String? reason,
  }) async {
    final response = await _client.request(
      'POST',
      '/admin/variants/${row.variantId}/stock',
      idempotencyKey: idempotencyKey,
      body: {
        'movementType': movementType,
        'quantityDelta': quantityDelta,
        'reason': reason,
      },
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '재고 조정 응답 형식이 올바르지 않습니다.',
      );
    }

    final updated = InventoryRowModel.fromJson(
      productId: row.productId,
      productName: row.productName,
      sku: row.sku,
      line: row.line,
      json: data,
    );

    if (updated.variantId != row.variantId) {
      throw const FormatException(
        '재고 조정 결과의 옵션 ID가 일치하지 않습니다.',
      );
    }

    return updated;
  }
}