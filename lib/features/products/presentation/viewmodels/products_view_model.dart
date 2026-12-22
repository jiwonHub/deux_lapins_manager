import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final productLookupsProvider =
FutureProvider<ProductLookups>((ref) async {
  final session = ref.watch(
    adminAuthViewModelProvider.select((state) => state.session),
  );

  if (session == null || session.isExpired) {
    throw StateError('관리자 로그인이 필요합니다.');
  }

  return ref.watch(adminProductRepositoryProvider).fetchLookups();
});

class ProductsState {
  const ProductsState({
    required this.all,
    this.query = '',
    this.line = '전체',
    this.status = '전체',
    this.publish = '전체',
    this.page = 1,
    this.pageSize = 20,
    this.loaded = false,
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final List<AdminProduct> all;
  final String query;
  final String line;
  final String status;
  final String publish;
  final int page;
  final int pageSize;
  final bool loaded;
  final bool loading;
  final bool saving;
  final String? errorMessage;

  List<AdminProduct> get visible {
    final normalized = query.trim().toLowerCase();
    return all.where((product) {
      final matchesQuery = normalized.isEmpty ||
          product.name.toLowerCase().contains(normalized) ||
          product.sku.toLowerCase().contains(normalized) ||
          product.season.toLowerCase().contains(normalized);
      final matchesLine = line == '전체' || product.line.label == line;
      final matchesStatus = status == '전체' || product.status.label == status;
      final matchesPublish =
          publish == '전체' || product.publishStatus.label == publish;
      return matchesQuery && matchesLine && matchesStatus && matchesPublish;
    }).toList();
  }

  int get totalItems => visible.length;

  int get totalPages {
    if (totalItems == 0) return 1;
    return ((totalItems - 1) ~/ pageSize) + 1;
  }

  int get effectivePage {
    if (page < 1) return 1;
    if (page > totalPages) return totalPages;
    return page;
  }

  List<AdminProduct> get paged {
    final items = visible;

    if (items.isEmpty) {
      return const [];
    }

    final start = (effectivePage - 1) * pageSize;
    final end = start + pageSize > items.length
        ? items.length
        : start + pageSize;

    return items.sublist(start, end);
  }

  ProductsState copyWith({
    List<AdminProduct>? all,
    String? query,
    String? line,
    String? status,
    String? publish,
    int? page,
    int? pageSize,
    bool? loaded,
    bool? loading,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProductsState(
      all: all ?? this.all,
      query: query ?? this.query,
      line: line ?? this.line,
      status: status ?? this.status,
      publish: publish ?? this.publish,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      loaded: loaded ?? this.loaded,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final productsViewModelProvider =
NotifierProvider<ProductsViewModel, ProductsState>(ProductsViewModel.new);

final productListDetailsProvider =
StreamProvider.autoDispose<
    Map<String, AsyncValue<ProductListDetails>>>((ref) {
  final selection = ref.watch(
    productsViewModelProvider.select(
          (state) => (
      state.all,
      state.paged.map((product) => product.id).join(','),
      ),
    ),
  );

  final repository = ref.watch(
    adminProductRepositoryProvider,
  );

  final ids = selection.$2.isEmpty
      ? const <String>[]
      : selection.$2.split(',');

  var disposed = false;

  ref.onDispose(() {
    disposed = true;
  });

  Future<MapEntry<String, AsyncValue<ProductListDetails>>>
  loadOne(String id) async {
    try {
      final details = await repository.fetchListDetails(id);

      return MapEntry(
        id,
        AsyncData<ProductListDetails>(details),
      );
    } catch (error, stackTrace) {
      return MapEntry(
        id,
        AsyncError<ProductListDetails>(error, stackTrace),
      );
    }
  }

  Stream<Map<String, AsyncValue<ProductListDetails>>>
  load() async* {
    final results =
    <String, AsyncValue<ProductListDetails>>{};

    yield Map.unmodifiable(results);

    const batchSize = 4;

    for (var start = 0;
    start < ids.length;
    start += batchSize) {
      if (disposed) return;

      final end = start + batchSize > ids.length
          ? ids.length
          : start + batchSize;

      final batch = ids.sublist(start, end);

      final loaded = await Future.wait(
        batch.map(loadOne),
      );

      if (disposed) return;

      results.addEntries(loaded);

      yield Map.unmodifiable(results);
    }
  }

  return load();
});

class ProductsViewModel extends Notifier<ProductsState> {
  int _generation = 0;

  @override
  ProductsState build() {
    ref.watch(
      adminAuthViewModelProvider.select(
            (state) => state.session,
      ),
    );

    _generation++;

    ref.onDispose(() {
      _generation++;
    });

    return const ProductsState(all: []);
  }

  void search(String value) {
    state = state.copyWith(
      query: value,
      page: 1,
    );
  }

  void selectLine(String value) {
    state = state.copyWith(
      line: value,
      page: 1,
    );
  }

  void selectStatus(String value) {
    state = state.copyWith(
      status: value,
      page: 1,
    );
  }

  void selectPublish(String value) {
    state = state.copyWith(
      publish: value,
      page: 1,
    );
  }

  void setPage(int value) {
    if (value < 1 || value > state.totalPages) {
      return;
    }

    state = state.copyWith(
      page: value,
    );
  }

  void setPageSize(int value) {
    state = state.copyWith(
      pageSize: value,
      page: 1,
    );
  }

  AdminProduct? getById(String productId) {
    for (final product in state.all) {
      if (product.id == productId) {
        return product;
      }
    }

    return null;
  }

  Future<AdminProduct?> fetchById(String productId) async {
    final generation = _generation;

    final product = await ref
        .read(adminProductRepositoryProvider)
        .fetchById(productId);

    if (generation != _generation) {
      throw StateError('관리자 세션이 변경되었습니다.');
    }

    return product;
  }

  Future<void> refresh() async {
    if (state.loading || state.saving) return;

    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) return;

    final generation = _generation;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final products = await ref
          .read(adminProductRepositoryProvider)
          .fetchAllSummaries();

      if (generation != _generation) return;

      state = state.copyWith(
        all: products,
        loaded: true,
        loading: false,
      );
    } catch (error) {
      if (generation != _generation) return;

      state = state.copyWith(
        loading: false,
        errorMessage: '$error',
      );
    }
  }

  Future<T> _mutate<T>(
      Future<T> Function(AdminProductRepository) action,
      ) async {
    if (state.saving || state.loading) {
      throw StateError('다른 상품 요청이 진행 중입니다.');
    }

    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    final generation = _generation;
    final repository = ref.read(adminProductRepositoryProvider);

    state = state.copyWith(
      saving: true,
      clearError: true,
    );

    late final T result;

    try {
      result = await action(repository);
    } catch (_) {
      if (generation == _generation) {
        state = state.copyWith(saving: false);
      }

      rethrow;
    }

    if (generation != _generation) {
      throw StateError('관리자 세션이 변경되었습니다.');
    }

    state = state.copyWith(
      saving: false,
    );

    return result;
  }

  Future<String> saveProduct(AdminProduct product) {
    return _mutate<String>(
          (repository) => repository.save(product),
    );
  }

  Future<void> saveInitialSizeSpecs({
    required String productId,
    required List<AdminSizeSpec> specs,
  }) {
    return _mutate<void>((_) async {
      await ref.read(adminSizeSpecRepositoryProvider)
          .replaceAll(
        productId: productId,
        specs: specs,
      );
    });
  }

  Future<void> saveInitialVariants({
    required String productId,
    required List<AdminProductVariant> variants,
    required void Function(AdminProductVariant) onSaved,
  }) {
    final generation = _generation;
    final session = ref.read(adminAuthViewModelProvider).session;

    final variantRepository = ref.read(
      adminProductVariantRepositoryProvider,
    );

    void ensureSession() {
      if (generation != _generation ||
          session == null ||
          session.isExpired ||
          !identical(
            session,
            ref.read(adminAuthViewModelProvider).session,
          )) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }
    }

    String optionKey(AdminProductVariant variant) {
      return '${variant.colorName.trim().toLowerCase()}'
          '|${variant.sizeName.trim().toLowerCase()}';
    }

    bool sameValues(
        AdminProductVariant a,
        AdminProductVariant b,
        ) {
      return a.variantSku == b.variantSku &&
          a.colorName == b.colorName &&
          a.colorHex?.toUpperCase() ==
              b.colorHex?.toUpperCase() &&
          a.sizeName == b.sizeName &&
          a.additionalPrice == b.additionalPrice &&
          a.stockQuantity == b.stockQuantity &&
          a.lowStockThreshold == b.lowStockThreshold &&
          a.active == b.active;
    }

    return _mutate<void>((_) async {
      ensureSession();

      final existing = await variantRepository.fetchAll(productId);

      ensureSession();

      for (final variant in variants) {
        ensureSession();

        final matches = existing.where(
              (item) => optionKey(item) == optionKey(variant),
        ).toList();

        if (matches.isNotEmpty) {
          if (matches.length == 1 &&
              sameValues(matches.first, variant)) {
            onSaved(variant);
            continue;
          }

          throw StateError(
            '${variant.colorName} / ${variant.sizeName} 옵션이 '
                '서버에 다른 설정으로 존재합니다. '
                '기존 저장 상태를 확인해주세요.',
          );
        }

        final saved = await variantRepository.save(
          productId: productId,
          variant: variant,
        );

        ensureSession();

        if (saved.id == null ||
            !sameValues(saved, variant)) {
          throw StateError(
            '${variant.colorName} / ${variant.sizeName} 옵션의 '
                '서버 저장 결과가 요청값과 일치하지 않습니다.',
          );
        }

        existing.add(saved);

        onSaved(variant);
      }
    });
  }

  Future<void> changePublishStatus(
      String productId,
      AdminPublishStatus status,
      ) {
    return _mutate<void>(
          (repository) => repository.changePublishStatus(
        productId: productId,
        status: status,
      ),
    );
  }

  Future<void> deleteProduct(String productId) async {
    await _mutate<void>(
          (repository) => repository.delete(productId),
    );

    state = state.copyWith(
      all: state.all
          .where((product) => product.id != productId)
          .toList(),
    );
  }
}
