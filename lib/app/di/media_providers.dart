import 'package:deux_lapins_manager/shared/data/repositories/firebase_media_auth_repository.dart';
import 'package:deux_lapins_manager/shared/data/repositories/firebase_media_storage_repository.dart';
import 'package:deux_lapins_manager/shared/domain/repositories/media_auth_repository.dart';
import 'package:deux_lapins_manager/shared/domain/repositories/media_storage_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final mediaStorageRepositoryProvider =
Provider<MediaStorageRepository>((ref) {
  return FirebaseMediaStorageRepository(
    FirebaseStorage.instance,
    FirebaseAuth.instance,
  );
});

final mediaAuthRepositoryProvider =
Provider<MediaAuthRepository>((ref) {
  return FirebaseMediaAuthRepository(
    FirebaseAuth.instance,
  );
});