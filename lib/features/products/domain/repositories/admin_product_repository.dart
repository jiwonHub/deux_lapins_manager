import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';

class ProductLookupItem {
  const ProductLookupItem({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;
}

class ProductLookups {
  const ProductLookups({
    required this.brands,
    required this.categories,
  });

  final List<ProductLookupItem> brands;
  final List<ProductLookupItem> categories;
}

typedef ProductListDetails = ({
  int stock,
  bool isLowStock,
  String? mainImageUrl,
});

abstract interface class AdminProductRepository {
  Future<List<AdminProduct>> fetchAllSummaries();

  Future<ProductListDetails> fetchListDetails(String productId);

  Future<AdminProduct> fetchById(String productId);

  Future<ProductLookups> fetchLookups();

  Future<String> save(AdminProduct product);

  Future<void> changePublishStatus({
    required String productId,
    required AdminPublishStatus status,
  });

  Future<void> delete(String productId);
}