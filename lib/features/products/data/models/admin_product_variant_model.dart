import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';

class AdminProductVariantModel {
  const AdminProductVariantModel._();

  static AdminProductVariant fromJson(
      Map<String, dynamic> json,
      ) {
    final active = json['isActive'] ?? json['active'];

    if (active is! bool) {
      throw const FormatException(
        '옵션 활성 상태 응답이 올바르지 않습니다.',
      );
    }

    return AdminProductVariant(
      id: json['id'] as int,
      variantSku: json['variantSku'] as String?,
      colorName: json['colorName'] as String,
      colorHex: json['colorHex'] as String?,
      sizeName: json['sizeName'] as String,
      additionalPrice: json['additionalPrice'] as int,
      stockQuantity: json['stockQuantity'] as int,
      lowStockThreshold: json['lowStockThreshold'] as int,
      active: active,
    );
  }

  static Map<String, dynamic> toJson(
      AdminProductVariant variant,
      ) {
    return {
      'variantSku': variant.variantSku,
      'colorName': variant.colorName,
      'colorHex': variant.colorHex?.toUpperCase(),
      'sizeName': variant.sizeName,
      'additionalPrice': variant.additionalPrice,
      if (variant.id == null)
        'stockQuantity': variant.stockQuantity,
      'lowStockThreshold': variant.lowStockThreshold,
      'isActive': variant.active,
    };
  }
}