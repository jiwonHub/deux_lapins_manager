import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/brands/domain/repositories/admin_brand_repository.dart';
import 'package:deux_lapins_manager/features/products/data/models/admin_product_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_repository.dart';

class AdminProductRepositoryImpl
    implements AdminProductRepository {
  AdminProductRepositoryImpl(
      this._client,
      this._brandRepository,
      );

  final AdminApiClient _client;
  final AdminBrandRepository _brandRepository;

  static const _path = '/admin/products';
  static const _pageSize = 100;

  List<Map<String, dynamic>> _readList(
      Map<String, dynamic> response,
      ) {
    final data = response['data'];

    if (data is! List) {
      throw const FormatException(
        '목록 응답 형식이 올바르지 않습니다.',
      );
    }

    return data
        .map((item) => Map<String, dynamic>.from(
      item as Map,
    ))
        .toList();
  }

  Map<String, dynamic> _readObject(
      Map<String, dynamic> response,
      ) {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '상품 응답 형식이 올바르지 않습니다.',
      );
    }

    return data;
  }

  int _requireId(String productId) {
    final id = int.tryParse(productId);

    if (id == null || id <= 0) {
      throw const FormatException(
        '올바르지 않은 상품 ID입니다.',
      );
    }

    return id;
  }

  Future<AdminProduct> _hydrate(
      Map<String, dynamic> product,
      ) async {
    final id = product['id'] as int;

    final responses = await Future.wait([
      _client.request(
        'GET',
        '$_path/$id/variants',
      ),
      _client.request(
        'GET',
        '$_path/$id/images',
      ),
    ]);

    return AdminProductModel.fromJson(
      product,
      variants: _readList(responses[0]),
      images: _readList(responses[1]),
    );
  }

  @override
  Future<List<AdminProduct>> fetchAllSummaries() async {
    final products = <AdminProduct>[];
    final loadedIds = <int>{};

    for (var page = 0; ; page++) {
      final response = await _client.request(
        'GET',
        _path,
        query: {
          'page': '$page',
          'size': '$_pageSize',
        },
      );

      final items = _readList(response);

      for (final item in items) {
        final id = item['id'] as int;

        if (!loadedIds.add(id)) {
          throw const FormatException(
            '상품 목록에 중복 데이터가 있습니다.',
          );
        }

        products.add(
          AdminProductModel.fromJson(
            item,
            variants: const [],
            images: const [],
          ),
        );
      }

      final meta = response['meta'];
      final totalPages =
      meta is Map ? meta['totalPages'] : null;

      if (items.isEmpty ||
          (totalPages is int
              ? page + 1 >= totalPages
              : items.length < _pageSize)) {
        break;
      }
    }

    return products;
  }

  @override
  Future<ProductListDetails> fetchListDetails(
      String productId,
      ) async {
    final id = _requireId(productId);

    final responses = await Future.wait([
      _client.request(
        'GET',
        '$_path/$id/variants',
      ),
      _client.request(
        'GET',
        '$_path/$id/images',
      ),
    ]);

    final variants = _readList(responses[0]);

    var stock = 0;
    var isLowStock = false;

    for (final variant in variants) {
      final quantity = variant['stockQuantity'] as int;
      final threshold = variant['lowStockThreshold'] as int;

      stock += quantity;

      if (quantity > 0 && quantity <= threshold) {
        isLowStock = true;
      }
    }

    final mainImages = _readList(responses[1])
        .where((image) => image['imageType'] == 'main')
        .toList()
      ..sort(
            (a, b) => (a['sortOrder'] as int)
            .compareTo(b['sortOrder'] as int),
      );

    return (
    stock: stock,
    isLowStock: isLowStock,
    mainImageUrl: mainImages.isEmpty
        ? null
        : mainImages.first['imageUrl'] as String,
    );
  }

  @override
  Future<AdminProduct> fetchById(
      String productId,
      ) async {
    final id = _requireId(productId);

    final response = await _client.request(
      'GET',
      '$_path/$id',
    );

    return _hydrate(_readObject(response));
  }

  @override
  Future<ProductLookups> fetchLookups() async {
    final responses = await Future.wait<
        List<ProductLookupItem>>([
      _brandRepository.fetchAll().then(
            (brands) => brands.map(
              (brand) => ProductLookupItem(
            id: brand.id,
            name: brand.name,
          ),
        ).toList(),
      ),
      _client.request(
        'GET',
        '/categories',
        requiresAuth: false,
      ).then(
            (response) => _readList(response).map(
              (item) => ProductLookupItem(
            id: item['id'] as int,
            name: item['name'] as String,
          ),
        ).toList(),
      ),
    ]);

    return ProductLookups(
      brands: responses[0],
      categories: responses[1],
    );
  }

  @override
  Future<String> save(AdminProduct product) async {
    final creating = product.id.isEmpty;

    final response = await _client.request(
      creating ? 'POST' : 'PUT',
      creating
          ? _path
          : '$_path/${_requireId(product.id)}',
      body: AdminProductModel.toJson(product),
    );

    final data = _readObject(response);
    final id = (data['id'] as int).toString();

    if (!creating && id != product.id) {
      throw const FormatException(
        '저장된 상품 ID가 일치하지 않습니다.',
      );
    }

    return id;
  }

  @override
  Future<void> changePublishStatus({
    required String productId,
    required AdminPublishStatus status,
  }) async {
    final id = _requireId(productId);

    await _client.request(
      'PATCH',
      '$_path/$id/publish-status',
      body: {
        'publishStatus': status.name,
      },
    );
  }

  @override
  Future<void> delete(String productId) async {
    final id = _requireId(productId);

    await _client.request(
      'DELETE',
      '$_path/$id',
    );
  }
}