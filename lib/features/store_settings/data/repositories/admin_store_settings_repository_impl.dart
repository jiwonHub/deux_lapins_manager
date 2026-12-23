import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/store_settings/data/models/admin_store_settings_model.dart';
import 'package:deux_lapins_manager/features/store_settings/domain/models/admin_store_settings.dart';
import 'package:deux_lapins_manager/features/store_settings/domain/repositories/admin_store_settings_repository.dart';

class AdminStoreSettingsRepositoryImpl
    implements AdminStoreSettingsRepository {
  AdminStoreSettingsRepositoryImpl(this._client);

  final AdminApiClient _client;

  AdminStoreSettings _parse(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '스토어 설정 응답 형식이 올바르지 않습니다.',
      );
    }

    return AdminStoreSettingsModel.fromJson(data);
  }

  @override
  Future<AdminStoreSettings> fetch() async {
    final response = await _client.request(
      'GET',
      '/store-settings',
      requiresAuth: false,
    );

    return _parse(response);
  }

  @override
  Future<AdminStoreSettings> save(
      AdminStoreSettings settings,
      ) async {
    final response = await _client.request(
      'PUT',
      '/admin/store-settings',
      body: AdminStoreSettingsModel.toJson(settings),
    );

    return _parse(response);
  }
}