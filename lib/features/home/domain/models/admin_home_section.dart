class AdminHomeSection {
  const AdminHomeSection({
    this.id,
    required this.contentKey,
    this.mainText,
    this.subText,
    this.buttonText,
    this.buttonRoute,
    this.mediaUrl,
    this.mediaType,
    this.sortOrder = 0,
    this.publishStatus = 'draft',
    this.productIds = const [],
    this.visible = true,
  });

  final int? id;
  final String contentKey;
  final String? mainText;
  final String? subText;
  final String? buttonText;
  final String? buttonRoute;
  final String? mediaUrl;
  final String? mediaType;
  final int sortOrder;
  final String publishStatus;
  final List<int> productIds;
  final bool visible;

  AdminHomeSection withMedia({
    required String? mediaUrl,
    required String? mediaType,
  }) {
    return AdminHomeSection(
      id: id,
      contentKey: contentKey,
      mainText: mainText,
      subText: subText,
      buttonText: buttonText,
      buttonRoute: buttonRoute,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      sortOrder: sortOrder,
      publishStatus: publishStatus,
      productIds: productIds,
      visible: visible,
    );
  }

  bool get isPublished => publishStatus == 'published';

  String get label => switch (contentKey) {
    'main_banner' => '메인 배너',
    'classic' => '클래식 컬렉션',
    'work' => '워크 컬렉션',
    'new_arrivals' => '신규 상품',
    _ => contentKey,
  };
}