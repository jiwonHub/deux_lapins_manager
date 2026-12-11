import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';

abstract interface class AdminSizeSpecRepository {
  Future<List<AdminSizeSpec>> fetchAll(String productId);

  Future<List<AdminSizeSpec>> replaceAll({
    required String productId,
    required List<AdminSizeSpec> specs,
  });
}