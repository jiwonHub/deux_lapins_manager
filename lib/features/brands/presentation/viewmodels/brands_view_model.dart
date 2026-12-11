import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/brands/domain/models/admin_managed_brand.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/products_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BrandSaveException implements Exception {
  const BrandSaveException(
      this.message, {
        this.requiresReload = false,
      });

  final String message;
  final bool requiresReload;

  @override
  String toString() => message;
}

final brandsViewModelProvider =
AsyncNotifierProvider.autoDispose<
    BrandsViewModel,
    List<AdminManagedBrand>>(
  BrandsViewModel.new,
);

class BrandsViewModel
    extends AutoDisposeAsyncNotifier<List<AdminManagedBrand>> {
  int _generation = 0;
  bool _saving = false;

  @override
  Future<List<AdminManagedBrand>> build() {
    final session = ref.watch(
      adminAuthViewModelProvider.select(
            (state) => state.session,
      ),
    );

    _generation++;
    _saving = false;

    ref.onDispose(() {
      _generation++;
    });

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    return ref
        .watch(adminBrandRepositoryProvider)
        .fetchAll();
  }

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty || name.length > 100) {
      return '브랜드명을 1~100자 이내로 입력해주세요.';
    }

    return null;
  }

  static String? validateSlug(
      String? value, {
        required List<AdminManagedBrand> brands,
        int? editingId,
      }) {
    final slug = value?.trim() ?? '';

    if (!RegExp(r'^[a-z0-9-]{1,100}$').hasMatch(slug)) {
      return '영문 소문자, 숫자, 하이픈만 입력해주세요.';
    }

    final duplicate = brands.any(
          (brand) =>
      brand.id != editingId &&
          brand.slug == slug,
    );

    if (duplicate) {
      return '이미 사용 중인 Slug입니다.';
    }

    return null;
  }

  Future<void> save({
    int? id,
    required String name,
    required String slug,
  }) async {
    final current = state.asData?.value;

    if (_saving || state.isLoading || current == null) {
      throw const BrandSaveException(
        '다른 브랜드 요청이 진행 중입니다.',
      );
    }

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw const BrandSaveException(
        '관리자 로그인이 필요합니다.',
      );
    }

    final normalizedName = name.trim();
    final normalizedSlug = slug.trim();

    final validationError =
        validateName(normalizedName) ??
            validateSlug(
              normalizedSlug,
              brands: current,
              editingId: id,
            );

    if (validationError != null) {
      throw BrandSaveException(validationError);
    }

    final generation = _generation;
    final repository =
    ref.read(adminBrandRepositoryProvider);

    _saving = true;

    try {
      final saved = await repository.save(
        id: id,
        name: normalizedName,
        slug: normalizedSlug,
      );

      if (generation != _generation) {
        throw const BrandSaveException(
          '관리자 세션이 변경되었습니다.',
          requiresReload: true,
        );
      }

      final updated =
      List<AdminManagedBrand>.of(current);

      final index = updated.indexWhere(
            (brand) => brand.id == saved.id,
      );

      if (index == -1) {
        updated.add(saved);
      } else {
        updated[index] = saved;
      }

      state = AsyncData(updated);

      ref.invalidate(productLookupsProvider);
    } on BrandSaveException {
      rethrow;
    } on AdminApiException catch (error) {
      final rejected = const {
        400,
        409,
        422,
      }.contains(error.statusCode);

      if (!rejected && generation == _generation) {
        ref.invalidate(productLookupsProvider);
      }

      throw BrandSaveException(
        error.code == null
            ? error.message
            : '${error.message} (${error.code})',
        requiresReload: !rejected,
      );
    } catch (error) {
      if (generation == _generation) {
        ref.invalidate(productLookupsProvider);
      }

      throw BrandSaveException(
        '브랜드 저장 실패: $error',
        requiresReload: true,
      );
    } finally {
      if (generation == _generation) {
        _saving = false;
      }
    }
  }
}