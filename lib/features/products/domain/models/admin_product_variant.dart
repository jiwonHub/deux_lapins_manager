class AdminProductVariant {
  const AdminProductVariant({
    this.id,
    this.variantSku,
    required this.colorName,
    this.colorHex,
    required this.sizeName,
    this.additionalPrice = 0,
    this.stockQuantity = 0,
    this.lowStockThreshold = 2,
    this.active = true,
  });

  final int? id;
  final String? variantSku;
  final String colorName;
  final String? colorHex;
  final String sizeName;
  final int additionalPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final bool active;
}