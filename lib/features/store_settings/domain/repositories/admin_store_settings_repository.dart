import 'package:deux_lapins_manager/features/store_settings/domain/models/admin_store_settings.dart';

abstract interface class AdminStoreSettingsRepository {
  Future<AdminStoreSettings> fetch();
  Future<AdminStoreSettings> save(AdminStoreSettings settings);
}