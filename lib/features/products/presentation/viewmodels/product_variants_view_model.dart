import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/inventory/presentation/viewmodels/inventory_view_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final productVariantsViewModelProvider =
AsyncNotifierProvider.autoDispose.family<
    ProductVariantsViewModel,
    List<AdminProductVariant>,
    String>(
  ProductVariantsViewModel.new,
);

class ProductVariantsViewModel
    extends AutoDisposeFamilyAsyncNotifier<
        List<AdminProductVariant>,
        String> {
  int _generation = 0;
  bool _saving = false;

  @override
  Future<List<AdminProductVariant>> build(
      String productId,
      ) async {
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
        .watch(adminProductVariantRepositoryProvider)
        .fetchAll(productId);
  }

  Future<AdminProductVariant> save(
      AdminProductVariant variant,
      ) async {
    final current = state.asData?.value;

    if (_saving || state.isLoading || current == null) {
      throw StateError('다른 옵션 요청이 진행 중입니다.');
    }

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    final duplicate = current.any(
          (item) =>
      item.id != variant.id &&
          item.colorName.trim().toLowerCase() ==
              variant.colorName.trim().toLowerCase() &&
          item.sizeName.trim().toLowerCase() ==
              variant.sizeName.trim().toLowerCase(),
    );

    if (duplicate) {
      throw const FormatException(
        '동일한 컬러와 사이즈의 옵션이 이미 존재합니다.',
      );
    }

    final generation = _generation;
    final repository =
    ref.read(adminProductVariantRepositoryProvider);

    _saving = true;

    try {
      final saved = await repository.save(
        productId: arg,
        variant: variant,
      );

      if (generation != _generation) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }

      final updated = List<AdminProductVariant>.of(current);

      final index = updated.indexWhere(
            (item) => item.id == saved.id,
      );

      if (index == -1) {
        updated.add(saved);
      } else {
        updated[index] = saved;
      }

      state = AsyncData(updated);

      ref.invalidate(inventoryViewModelProvider);

      return saved;
    } finally {
      if (generation == _generation) {
        _saving = false;
      }
    }
  }
}