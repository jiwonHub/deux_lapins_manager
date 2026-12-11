import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';

class AdminSizeSpecModel {
  const AdminSizeSpecModel._();

  static AdminSizeSpec fromJson(Map<String, dynamic> json) {
    final sizeName = json['sizeName'];
    final specName = json['specName'];
    final valueCm = json['valueCm'];
    final sortOrder = json['sortOrder'];

    if (sizeName is! String ||
        sizeName.trim().isEmpty ||
        specName is! String ||
        specName.trim().isEmpty ||
        valueCm is! num ||
        !valueCm.isFinite ||
        valueCm <= 0 ||
        sortOrder is! int) {
      throw const FormatException(
        '실측표 응답 형식이 올바르지 않습니다.',
      );
    }

    return AdminSizeSpec(
      sizeName: sizeName,
      specName: specName,
      valueCm: valueCm.toDouble(),
      sortOrder: sortOrder,
    );
  }

  static Map<String, dynamic> toJson(AdminSizeSpec spec) {
    return {
      'sizeName': spec.sizeName,
      'specName': spec.specName,
      'valueCm': spec.valueCm,
      'sortOrder': spec.sortOrder,
    };
  }
}