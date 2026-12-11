import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';

typedef JournalImage = ({
  String imageUrl,
  String? storageKey,
  String imageType,
  int sortOrder,
});

typedef JournalPageData = ({
  List<ManagedJournal> journals,
  int totalElements,
  int totalPages,
});

class ManagedJournal {
  const ManagedJournal({
    this.id,
    required this.title,
    this.category,
    this.body,
    this.publishAt,
    required this.publishStatus,
    this.images = const [],
    this.relatedProductIds = const [],
  });

  final int? id;
  final String title;
  final String? category;
  final String? body;
  final DateTime? publishAt;
  final AdminContentPublishStatus publishStatus;
  final List<JournalImage> images;
  final List<int> relatedProductIds;

  bool get isScheduled =>
      publishStatus == AdminContentPublishStatus.published &&
      publishAt != null &&
      publishAt!.isAfter(DateTime.now());

  String? get coverImageUrl {
    final covers = images.where((image) => image.imageType == 'cover').toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return covers.isEmpty ? null : covers.first.imageUrl;
  }
}
