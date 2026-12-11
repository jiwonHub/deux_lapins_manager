import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';

class AdminHomeSectionModel {
  const AdminHomeSectionModel._();

  static AdminHomeSection fromJson(Map<String, dynamic> json) {
    return AdminHomeSection(
      id: json['id'] as int,
      contentKey: json['contentKey'] as String,
      mainText: json['mainText'] as String?,
      subText: json['subText'] as String?,
      buttonText: json['buttonText'] as String?,
      buttonRoute: json['buttonRoute'] as String?,
      mediaUrl: json['mediaUrl'] as String?,
      mediaType: json['mediaType'] as String?,
      sortOrder: json['sortOrder'] as int? ?? 0,
      publishStatus: json['publishStatus'] as String? ?? 'draft',
      productIds: (json['productIds'] as List<dynamic>? ?? [])
          .map((id) => id as int)
          .toList(growable: false),
      visible: json['isVisible'] as bool,
    );
  }

  static Map<String, dynamic> toJson(AdminHomeSection section) {
    return {
      'contentKey': section.contentKey,
      'mainText': section.mainText,
      'subText': section.subText,
      'buttonText': section.buttonText,
      'buttonRoute': section.buttonRoute,
      'mediaUrl': section.mediaUrl,
      'mediaType': section.mediaType,
      'sortOrder': section.sortOrder,
      'publishStatus': section.publishStatus,
      'productIds': section.productIds,
      'visible': section.visible,
    };
  }
}