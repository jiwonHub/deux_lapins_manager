import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';
import 'package:deux_lapins_manager/features/journals/domain/models/managed_journal.dart';

abstract final class ManagedJournalModel {
  static ManagedJournal fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as List)
        .map((value) {
      final image = Map<String, dynamic>.from(value as Map);

      final JournalImage result = (
      imageUrl: image['imageUrl'] as String,
      storageKey: image['storageKey'] as String?,
      imageType: image['imageType'] as String,
      sortOrder: image['sortOrder'] as int,
      );

      return result;
    })
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final publishAt = json['publishAt'] as String?;

    return ManagedJournal(
      id: json['id'] as int,
      title: json['title'] as String,
      category: json['category'] as String?,
      body: json['body'] as String?,
      publishAt: publishAt == null
          ? null
          : DateTime.parse(publishAt).toLocal(),
      publishStatus: switch (json['publishStatus']) {
        'draft' => AdminContentPublishStatus.draft,
        'published' => AdminContentPublishStatus.published,
        _ => throw const FormatException(
          '알 수 없는 저널 공개 상태입니다.',
        ),
      },
      images: List.unmodifiable(images),
      relatedProductIds: List<int>.unmodifiable(
        json['productIds'] as List,
      ),
    );
  }

  static Map<String, dynamic> toJson(ManagedJournal journal) {
    return {
      'title': journal.title,
      'category': journal.category,
      'body': journal.body,
      'publishStatus': journal.publishStatus.name,
      'publishAt': journal.publishAt?.toUtc().toIso8601String(),
      'images': journal.images.map((image) {
        return {
          'imageUrl': image.imageUrl,
          if (image.storageKey != null)
            'storageKey': image.storageKey,
          'imageType': image.imageType,
          'sortOrder': image.sortOrder,
        };
      }).toList(),
      'productIds': journal.relatedProductIds,
    };
  }
}