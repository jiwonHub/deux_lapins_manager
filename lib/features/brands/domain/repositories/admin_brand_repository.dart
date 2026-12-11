import 'package:deux_lapins_manager/features/brands/domain/models/admin_managed_brand.dart';

abstract interface class AdminBrandRepository {
  Future<List<AdminManagedBrand>> fetchAll();

  Future<AdminManagedBrand> save({
    int? id,
    required String name,
    required String slug,
  });
}