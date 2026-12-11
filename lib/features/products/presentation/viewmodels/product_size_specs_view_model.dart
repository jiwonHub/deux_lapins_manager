import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final productSizeSpecsViewModelProvider =
AsyncNotifierProvider.autoDispose.family<
    ProductSizeSpecsViewModel,
    List<AdminSizeSpec>,
    String>(
  ProductSizeSpecsViewModel.new,
);

class ProductSizeSpecsViewModel
    extends AutoDisposeFamilyAsyncNotifier<
        List<AdminSizeSpec>,
        String> {
  int _generation = 0;
  bool _saving = false;

  @override
  Future<List<AdminSizeSpec>> build(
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
      throw StateError(
        '관리자 로그인이 필요합니다.',
      );
    }

    return ref
        .watch(adminSizeSpecRepositoryProvider)
        .fetchAll(productId);
  }

  Future<void> replace(
      List<AdminSizeSpec> specs,
      ) async {
    if (_saving ||
        state.isLoading ||
        state.asData == null) {
      throw StateError(
        '실측표 요청이 진행 중입니다.',
      );
    }

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError(
        '관리자 로그인이 필요합니다.',
      );
    }

    final generation = _generation;
    final repository =
    ref.read(adminSizeSpecRepositoryProvider);

    _saving = true;

    try {
      final saved = await repository.replaceAll(
        productId: arg,
        specs: specs,
      );

      if (generation != _generation) {
        throw StateError(
          '관리자 세션이 변경되었습니다.',
        );
      }

      state = AsyncData(saved);
    } finally {
      if (generation == _generation) {
        _saving = false;
      }
    }
  }
}