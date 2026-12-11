import 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';

class InventoryRowModel {
  const InventoryRowModel._();

  static InventoryRow fromJson({
    required String productId,
    required String productName,
    required String sku,
    required String? line,
    required Map<String, dynamic> json,
  }) {
    return InventoryRow(
      productId: productId,
      variantId: json['id'] as int,
      productName: productName,
      sku: sku,
      line: line,
      color: json['colorName'] as String,
      size: json['sizeName'] as String,
      quantity: json['stockQuantity'] as int,
      lowStockThreshold: json['lowStockThreshold'] as int,
      active: json['isActive'] as bool,
    );
  }
}