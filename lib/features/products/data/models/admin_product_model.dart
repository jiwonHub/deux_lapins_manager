import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';

class AdminProductModel {
  const AdminProductModel._();

  static bool _readBool(
      Map<String, dynamic> json,
      String actualKey,
      String swaggerKey,
      ) {
    final value = json[actualKey] ?? json[swaggerKey];

    if (value is! bool) {
      throw FormatException(
        '상품 응답의 $actualKey 필드가 올바르지 않습니다.',
      );
    }

    return value;
  }

  static AdminProduct fromJson(
      Map<String, dynamic> json, {
        required List<Map<String, dynamic>> variants,
        required List<Map<String, dynamic>> images,
      }) {
    final inventory = variants.map((variant) {
      return AdminInventoryItem(
        color: variant['colorName'] as String,
        size: variant['sizeName'] as String,
        quantity: variant['stockQuantity'] as int,
        lowStockThreshold:
        variant['lowStockThreshold'] as int,
        active: _readBool(
          variant,
          'isActive',
          'active',
        ),
      );
    }).toList();

    final sortedImages =
    List<Map<String, dynamic>>.of(images)
      ..sort(
            (a, b) => (a['sortOrder'] as int)
            .compareTo(b['sortOrder'] as int),
      );

    String? mainImageUrl = json['mainImageUrl'] as String?;

    for (final image in sortedImages) {
      if (image['imageType'] == 'main') {
        mainImageUrl = image['imageUrl'] as String;
        break;
      }
    }

    final detailImageUrls = sortedImages
        .where((image) => image['imageType'] == 'detail')
        .map((image) => image['imageUrl'] as String)
        .toList();

    final rawLine = json['line'] as String?;

    return AdminProduct(
      id: (json['id'] as int).toString(),
      name: json['name'] as String,
      sku: json['productCode'] as String,
      brandId: json['brandId'] as int,
      categoryId: json['categoryId'] as int,
      line: switch (rawLine) {
        'classic' => AdminProductLine.classic,
        'work' => AdminProductLine.work,
        _ => AdminProductLine.unclassified,
      },
      rawLine: rawLine,
      season: json['season'] as String? ?? '',
      price: json['price'] as int,
      salePrice: json['salePrice'] as int?,
      description: json['description'] as String? ?? '',
      material: json['material'] as String? ?? '',
      fit: json['fit'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      care: json['care'] as String? ?? '',
      status: switch (json['saleStatus']) {
        'selling' => AdminProductStatus.selling,
        'sold_out' => AdminProductStatus.soldOut,
        'hidden' => AdminProductStatus.hidden,
        _ => throw const FormatException(
          '알 수 없는 판매 상태입니다.',
        ),
      },
      publishStatus: switch (json['publishStatus']) {
        'draft' => AdminPublishStatus.draft,
        'published' => AdminPublishStatus.published,
        _ => throw const FormatException(
          '알 수 없는 게시 상태입니다.',
        ),
      },
      updatedAt: DateTime.parse(
        json['updatedAt'] as String,
      ).toLocal(),
      inventory: inventory,
      colors: inventory
          .map((item) => item.color)
          .toSet()
          .toList(),
      sizes: inventory
          .map((item) => item.size)
          .toSet()
          .toList(),
      isNew: _readBool(json, 'isNew', 'new'),
      isBest: _readBool(json, 'isBest', 'best'),
      isPremium: _readBool(
        json,
        'isPremium',
        'premium',
      ),
      mainImageUrl: mainImageUrl,
      detailImageUrls: detailImageUrls,
      totalStockQuantity: json['totalStockQuantity'] as int?,
      listLowStockOptionCount:
      json['lowStockOptionCount'] as int?,
    );
  }

  static String? _optional(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static Map<String, dynamic> toJson(
      AdminProduct product,
      ) {
    return {
      'brandId': product.brandId,
      'categoryId': product.categoryId,
      'productCode': product.sku,
      'name': product.name,
      'line': product.line == AdminProductLine.unclassified
          ? product.rawLine
          : product.line.name,
      'season': _optional(product.season),
      'price': product.price,
      'salePrice': product.salePrice,
      'description': _optional(product.description),
      'material': _optional(product.material),
      'fit': _optional(product.fit),
      'detail': _optional(product.detail),
      'care': _optional(product.care),
      'saleStatus': switch (product.status) {
        AdminProductStatus.selling => 'selling',
        AdminProductStatus.soldOut => 'sold_out',
        AdminProductStatus.hidden => 'hidden',
      },
      'isNew': product.isNew,
      'isBest': product.isBest,
      'isPremium': product.isPremium,
    };
  }
}