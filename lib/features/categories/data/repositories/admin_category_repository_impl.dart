import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import '../../domain/models/admin_category.dart';
import '../../domain/repositories/admin_category_repository.dart';
import '../models/admin_category_model.dart';

class AdminCategoryRepositoryImpl
    implements AdminCategoryRepository {
  AdminCategoryRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/categories';

  @override
  Future<List<AdminCategory>> fetchAll() async {
    final response = await _client.request('GET', _path);
    final data = response['data'];

    if (data is! List) {
      throw const FormatException(
        '카테고리 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    return data
        .map(
          (item) => AdminCategoryModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  @override
  Future<void> save({
    int? id,
    required AdminCategoryDraft draft,
  }) async {
    await _client.request(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: AdminCategoryModel.toJson(draft),
    );
  }

  @override
  Future<void> delete(int id) async {
    await _client.request('DELETE', '$_path/$id');
  }

  @override
  Future<void> reorder(List<int> categoryIds) async {
    await _client.request(
      'PUT',
      '$_path/sort-order',
      body: {'categoryIds': categoryIds},
    );
  }
}