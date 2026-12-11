import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/products_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/admin_category.dart';
import '../../domain/repositories/admin_category_repository.dart';

final categoriesViewModelProvider =
AsyncNotifierProvider.autoDispose<
    CategoriesViewModel,
    List<AdminCategory>>(
  CategoriesViewModel.new,
);

class CategoriesViewModel
    extends AutoDisposeAsyncNotifier<List<AdminCategory>> {
  int _generation = 0;
  bool _saving = false;

  @override
  Future<List<AdminCategory>> build() async {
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

    return ref.watch(adminCategoryRepositoryProvider)
        .fetchAll();
  }

  Future<void> _mutate(
      Future<void> Function(AdminCategoryRepository) action,
      ) async {
    if (_saving || state.isLoading || state.asData == null) {
      throw StateError('다른 카테고리 요청이 진행 중입니다.');
    }

    final generation = _generation;
    final repository = ref.read(adminCategoryRepositoryProvider);

    _saving = true;
    state = const AsyncLoading();

    try {
      await action(repository);

      if (generation != _generation) return;

      ref.invalidate(productLookupsProvider);

      final updated = await repository.fetchAll();

      if (generation != _generation) return;

      state = AsyncData(updated);
    } catch (error, stack) {
      if (generation == _generation) {
        ref.invalidate(productLookupsProvider);
        state = AsyncError(error, stack);
      }

      rethrow;
    } finally {
      if (generation == _generation) {
        _saving = false;
      }
    }
  }

  Future<void> save({
    int? id,
    required AdminCategoryDraft draft,
  }) {
    final code = draft.code.trim().toUpperCase();
    final name = draft.name.trim();

    if (!RegExp(r'^[A-Z0-9_]{1,20}$').hasMatch(code) ||
        code == 'ALL') {
      throw const FormatException(
        '카테고리 코드를 확인해주세요. ALL은 사용할 수 없습니다.',
      );
    }

    if (name.isEmpty || name.length > 50) {
      throw const FormatException(
        '카테고리명은 1~50자 이내로 입력해주세요.',
      );
    }

    final current = state.asData?.value ?? [];

    if (current.any(
          (item) => item.id != id && item.code == code,
    )) {
      throw StateError('이미 등록된 카테고리 코드입니다.');
    }

    return _mutate(
          (repository) => repository.save(
        id: id,
        draft: (
        code: code,
        name: name,
        sortOrder: draft.sortOrder,
        isActive: draft.isActive,
        ),
      ),
    );
  }

  Future<void> delete(AdminCategory category) {
    if (!category.deletable) {
      throw StateError(
        '연결된 상품이 있어 삭제할 수 없습니다. 비활성화해주세요.',
      );
    }

    return _mutate(
          (repository) => repository.delete(category.id),
    );
  }

  Future<void> move(int index, int direction) async {
    final current = state.asData?.value;

    if (current == null) return;

    final nextIndex = index + direction;

    if (index < 0 ||
        index >= current.length ||
        nextIndex < 0 ||
        nextIndex >= current.length) {
      return;
    }

    final ids = current.map((item) => item.id).toList();
    final id = ids.removeAt(index);

    ids.insert(nextIndex, id);

    await _mutate(
          (repository) => repository.reorder(ids),
    );
  }
}