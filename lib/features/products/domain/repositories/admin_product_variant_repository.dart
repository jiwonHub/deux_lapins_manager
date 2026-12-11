import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';

abstract interface class AdminProductVariantRepository {
  Future<List<AdminProductVariant>> fetchAll(String productId);

  Future<AdminProductVariant> save({
    required String productId,
    required AdminProductVariant variant,
  });
}