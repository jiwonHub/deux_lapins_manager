import 'dart:typed_data';

class UploadedMedia {
  const UploadedMedia({
    required this.imageUrl,
    required this.storageKey,
    required this.mediaType,
  });

  final String imageUrl;
  final String storageKey;
  final String mediaType;
}

enum MediaPurpose {
  home,
  products,
  journals,
}

abstract interface class MediaStorageRepository {
  Future<UploadedMedia> upload({
    required Uint8List bytes,
    required String fileName,
    required MediaPurpose purpose,
    void Function(double progress)? onProgress,
  });
}