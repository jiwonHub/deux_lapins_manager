import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';

class HomeProductOption {
  const HomeProductOption({
    required this.id,
    required this.name,
    required this.sku,
  });

  final int id;
  final String name;
  final String sku;
}

abstract interface class AdminHomeSectionRepository {
  Future<List<HomeProductOption>> fetchProducts();

  Future<List<AdminHomeSection>> fetchAll();

  Future<AdminHomeSection> save(AdminHomeSection section);

  Future<void> delete(int id);
}