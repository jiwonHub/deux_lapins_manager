import 'package:deux_lapins_manager/features/store_settings/domain/models/admin_store_settings.dart';

abstract final class AdminStoreSettingsModel {
  static AdminStoreSettings fromJson(Map<String, dynamic> json) {
    return AdminStoreSettings(
      shippingFee: json['shippingFee'] as int,
      freeShippingThreshold: json['freeShippingThreshold'] as int?,
      jejuExtraFee: json['jejuExtraFee'] as int,
      islandExtraFee: json['islandExtraFee'] as int,
      carrier: json['carrier'] as String? ?? '',
      originAddress: json['originAddress'] as String? ?? '',
      returnAddress: json['returnAddress'] as String? ?? '',
      csPhone: json['csPhone'] as String? ?? '',
      csEmail: json['csEmail'] as String? ?? '',
      csHours: json['csHours'] as String? ?? '',
      defaultGuide: json['defaultGuide'] as String? ?? '',
    );
  }

  static String? _optional(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static Map<String, dynamic> toJson(AdminStoreSettings settings) {
    return {
      'shippingFee': settings.shippingFee,
      'freeShippingThreshold': settings.freeShippingThreshold,
      'jejuExtraFee': settings.jejuExtraFee,
      'islandExtraFee': settings.islandExtraFee,
      'carrier': _optional(settings.carrier),
      'originAddress': _optional(settings.originAddress),
      'returnAddress': _optional(settings.returnAddress),
      'csPhone': _optional(settings.csPhone),
      'csEmail': _optional(settings.csEmail),
      'csHours': _optional(settings.csHours),
      'defaultGuide': _optional(settings.defaultGuide),
    };
  }
}