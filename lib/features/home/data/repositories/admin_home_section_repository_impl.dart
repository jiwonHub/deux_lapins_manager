import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/home/data/models/admin_home_section_model.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';
import 'package:deux_lapins_manager/features/home/domain/repositories/admin_home_section_repository.dart';

class AdminHomeSectionRepositoryImpl
    implements AdminHomeSectionRepository {
  AdminHomeSectionRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/home-contents';

  @override
  Future<List<AdminHomeSection>> fetchAll() async {
    final response = await _client.request('GET', _path);
    final data = response['data'];

    if (data is! List) {
      throw const FormatException('홈 콘텐츠 목록 응답 형식이 올바르지 않습니다.');
    }

    return data
        .map(
          (item) => AdminHomeSectionModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  @override
  Future<AdminHomeSection> save(AdminHomeSection section) async {
    final id = section.id;

    final response = await _client.request(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: AdminHomeSectionModel.toJson(section),
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('홈 콘텐츠 저장 응답 형식이 올바르지 않습니다.');
    }

    return AdminHomeSectionModel.fromJson(data);
  }

  @override
  Future<List<HomeProductOption>> fetchProducts() async {
    final products = <HomeProductOption>[];

    for (var page = 0; ; page++) {
      final response = await _client.request(
        'GET',
        '/admin/products',
        query: {
          'page': '$page',
          'size': '100',
        },
      );

      final data = response['data'];

      if (data is! List) {
        throw const FormatException('상품 목록 응답 형식이 올바르지 않습니다.');
      }

      for (final item in data) {
        final json = Map<String, dynamic>.from(item as Map);

        products.add(
          HomeProductOption(
            id: json['id'] as int,
            name: json['name'] as String,
            sku: json['productCode'] as String,
          ),
        );
      }

      final meta = response['meta'];
      final totalPages = meta is Map ? meta['totalPages'] : null;

      if (data.isEmpty ||
          (totalPages is int
              ? page + 1 >= totalPages
              : data.length < 100)) {
        break;
      }
    }

    return products;
  }

  @override
  Future<void> delete(int id) async {
    await _client.request('DELETE', '$_path/$id');
  }
}