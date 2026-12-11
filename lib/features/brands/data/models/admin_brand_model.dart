import 'package:deux_lapins_manager/features/brands/domain/models/admin_managed_brand.dart';

abstract final class AdminBrandModel {
  static AdminManagedBrand fromJson(
      Map<String, dynamic> json,
      ) {
    final id = json['id'];
    final name = json['name'];
    final slug = json['slug'];

    if (id is! int ||
        id <= 0 ||
        name is! String ||
        name.trim().isEmpty ||
        slug is! String) {
      throw const FormatException(
        '브랜드 응답 형식이 올바르지 않습니다.',
      );
    }

    return AdminManagedBrand(
      id: id,
      name: name,
      slug: slug,
    );
  }

  static Map<String, dynamic> toJson({
    required String name,
    required String slug,
  }) {
    return {
      'name': name.trim(),
      'slug': slug.trim(),
    };
  }
}