import 'dart:typed_data';

import 'package:deux_lapins_manager/shared/domain/repositories/media_storage_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class FirebaseMediaStorageRepository
    implements MediaStorageRepository {
  FirebaseMediaStorageRepository(this._storage, this._auth);

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  static const _contentTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'webm': 'video/webm',
  };

  @override
  Future<UploadedMedia> upload({
    required Uint8List bytes,
    required String fileName,
    required MediaPurpose purpose,
    void Function(double progress)? onProgress,
  }) async {
    if (_auth.currentUser == null) {
      throw StateError('Firebase 관리자 인증이 필요합니다.');
    }

    if (bytes.isEmpty) {
      throw const FormatException('비어 있는 파일입니다.');
    }

    if (bytes.length > 30 * 1024 * 1024) {
      throw const FormatException('30MB 이하의 파일만 등록할 수 있습니다.');
    }

    final extension = fileName.split('.').last.toLowerCase();
    final contentType = _contentTypes[extension];

    if (contentType == null) {
      throw const FormatException('지원하지 않는 파일 형식입니다.');
    }

    final isVideo = contentType.startsWith('video/');

    if (isVideo && purpose != MediaPurpose.home) {
      throw const FormatException('이미지 파일만 등록할 수 있습니다.');
    }

    final uniqueId = const Uuid().v4();

    final storageRef = _storage.ref(
      'media/${purpose.name}/$uniqueId.$extension',
    );

    if (kDebugMode) {
      debugPrint('========== MEDIA UPLOAD REQUEST ==========');
      debugPrint('FILE: $fileName');
      debugPrint('SIZE: ${bytes.length}');
      debugPrint('TYPE: $contentType');
      debugPrint('STORAGE KEY: ${storageRef.fullPath}');
      debugPrint('==========================================');
    }

    final task = storageRef.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );

    final subscription = task.snapshotEvents.listen(
          (snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress?.call(
            snapshot.bytesTransferred / snapshot.totalBytes,
          );
        }
      },
      onError: (Object error) {
        if (kDebugMode) {
          debugPrint('[MEDIA UPLOAD EVENT ERROR] $error');
        }
      },
    );

    try {
      await task;

      final imageUrl = await storageRef.getDownloadURL();

      if (imageUrl.length > 500) {
        throw const FormatException(
          '발급된 미디어 URL이 API의 최대 길이를 초과했습니다.',
        );
      }

      if (kDebugMode) {
        debugPrint('========== MEDIA UPLOAD SUCCESS ==========');
        debugPrint('STORAGE KEY: ${storageRef.fullPath}');
        debugPrint('URL ISSUED: true');
        debugPrint('URL LENGTH: ${imageUrl.length}');
        debugPrint('==========================================');
      }

      return UploadedMedia(
        imageUrl: imageUrl,
        storageKey: storageRef.fullPath,
        mediaType: isVideo ? 'video' : 'image',
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('[MEDIA UPLOAD ERROR] $error');
        debugPrintStack(stackTrace: stack);
      }

      rethrow;
    } finally {
      await subscription.cancel();
    }
  }
}