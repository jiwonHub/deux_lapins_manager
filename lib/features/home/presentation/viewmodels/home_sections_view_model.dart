import 'dart:typed_data';

import 'package:deux_lapins_manager/app/di/media_providers.dart';
import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/shared/domain/repositories/media_storage_repository.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';
import 'package:deux_lapins_manager/features/home/domain/repositories/admin_home_section_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final homeProductOptionsProvider =
FutureProvider.autoDispose<List<HomeProductOption>>((ref) async {
  final session = ref.watch(
    adminAuthViewModelProvider.select((state) => state.session),
  );

  if (session == null || session.isExpired) {
    return [];
  }

  return ref.watch(adminHomeSectionRepositoryProvider).fetchProducts();
});

final homeSectionsViewModelProvider =
AsyncNotifierProvider<HomeSectionsViewModel, List<AdminHomeSection>>(
  HomeSectionsViewModel.new,
);

class HomeSectionsViewModel
    extends AsyncNotifier<List<AdminHomeSection>> {
  bool _mutating = false;

  @override
  Future<List<AdminHomeSection>> build() async {
    final session = ref.watch(
      adminAuthViewModelProvider.select((state) => state.session),
    );

    if (session == null || session.isExpired) {
      return [];
    }

    final sections = await ref
        .watch(adminHomeSectionRepositoryProvider)
        .fetchAll();

    sections.sort(
          (a, b) => a.sortOrder.compareTo(b.sortOrder),
    );

    return sections;
  }

  Future<UploadedMedia> uploadMedia({
    required Uint8List bytes,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    final uploaded = await ref
        .read(mediaStorageRepositoryProvider)
        .upload(
      bytes: bytes,
      fileName: fileName,
      purpose: MediaPurpose.home,
      onProgress: onProgress,
    );

    final currentSession =
        ref.read(adminAuthViewModelProvider).session;

    if (!identical(session, currentSession) || session.isExpired) {
      throw StateError('관리자 세션이 만료되었습니다.');
    }

    return uploaded;
  }

  Future<void> save(AdminHomeSection section) async {
    if (state.isLoading || _mutating) {
      throw StateError('홈 콘텐츠 요청이 진행 중입니다.');
    }

    final session = ref.read(adminAuthViewModelProvider).session;

    _mutating = true;

    try {
      await ref
          .read(adminHomeSectionRepositoryProvider)
          .save(section);

      if (identical(
        ref.read(adminAuthViewModelProvider).session,
        session,
      )) {
        ref.invalidateSelf();
      }
    } finally {
      _mutating = false;
    }
  }

  Future<void> delete(int id) async {
    if (state.isLoading || _mutating) {
      throw StateError('홈 콘텐츠 요청이 진행 중입니다.');
    }

    final session = ref.read(adminAuthViewModelProvider).session;

    _mutating = true;

    try {
      await ref
          .read(adminHomeSectionRepositoryProvider)
          .delete(id);

      if (identical(
        ref.read(adminAuthViewModelProvider).session,
        session,
      )) {
        ref.invalidateSelf();
      }
    } finally {
      _mutating = false;
    }
  }
}