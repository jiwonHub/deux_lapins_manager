class InventoryRow {
  const InventoryRow({
    required this.productId,
    required this.variantId,
    required this.productName,
    required this.sku,
    required this.line,
    required this.color,
    required this.size,
    required this.quantity,
    required this.lowStockThreshold,
    required this.active,
  });

  final String productId;
  final int variantId;
  final String productName;
  final String sku;
  final String? line;
  final String color;
  final String size;
  final int quantity;
  final int lowStockThreshold;
  final bool active;

  bool get isSoldOut => quantity <= 0;

  bool get isLowStock =>
      quantity > 0 && quantity <= lowStockThreshold;

  String get lineLabel => switch (line) {
    'classic' => '클래식',
    'work' => '워크',
    null || '' => '-',
    _ => line!,
  };
}