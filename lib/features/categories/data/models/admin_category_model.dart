import '../../domain/models/admin_category.dart';

abstract final class AdminCategoryModel {
  static AdminCategory fromJson(Map<String, dynamic> json) {
    return AdminCategory(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      sortOrder: json['sortOrder'] as int,
      isActive: json['isActive'] as bool,
      productCount: json['productCount'] as int,
      deletable: json['deletable'] as bool,
    );
  }

  static Map<String, dynamic> toJson(
      AdminCategoryDraft draft,
      ) {
    return {
      'code': draft.code.trim().toUpperCase(),
      'name': draft.name.trim(),
      'sortOrder': draft.sortOrder,
      'isActive': draft.isActive,
    };
  }
}