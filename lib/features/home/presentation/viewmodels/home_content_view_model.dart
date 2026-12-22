import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeContentState {
  const HomeContentState({
    required this.content,
    required this.products,
    this.loading = false,
    this.saving = false,
    this.contentLoaded = false,
    this.errorMessage,
  });

  final AdminHomeContent content;
  final List<AdminProduct> products;
  final bool loading;
  final bool saving;
  final bool contentLoaded;
  final String? errorMessage;

  HomeContentState copyWith({
    AdminHomeContent? content,
    List<AdminProduct>? products,
    bool? loading,
    bool? saving,
    bool? contentLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HomeContentState(
      content: content ?? this.content,
      products: products ?? this.products,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      contentLoaded: contentLoaded ?? this.contentLoaded,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final homeContentViewModelProvider =
    NotifierProvider<HomeContentViewModel, HomeContentState>(
  HomeContentViewModel.new,
);

class HomeContentViewModel extends Notifier<HomeContentState> {
  @override
  HomeContentState build() {
    final repository = ref.read(adminRepositoryProvider);
    Future<void>.microtask(refresh);
    return HomeContentState(
      content: repository.getHomeContent(),
      products: repository.getProducts(),
    );
  }

  Future<void> refresh() async {
    if (state.saving || state.loading) return;
    state = state.copyWith(loading: true, clearError: true);
    final repository = ref.read(adminRepositoryProvider);

    try {
      final content = await repository.fetchHomeContentApi();

      state = state.copyWith(
        content: content,
        contentLoaded: true,
      );
    } catch (error) {
      state = state.copyWith(
        loading: false,
        errorMessage: '$error',
      );
      return;
    }

    try {
      final products = await repository.fetchProductsApi();

      state = state.copyWith(
        products: products,
        loading: false,
      );
    } catch (error) {
      state = state.copyWith(
        products: repository.getProducts(),
        loading: false,
        errorMessage: '콘텐츠는 불러왔지만 상품 목록 조회에 실패했습니다: $error',
      );
    }
  }

  Future<void> save(AdminHomeContent content) async {
    if (state.saving || state.loading) {
      throw StateError('홈페이지 콘텐츠 요청이 진행 중입니다.');
    }
    state = state.copyWith(saving: true, clearError: true);
    try {
      final saved = await ref.read(adminRepositoryProvider).saveHomeContentApi(content);
      state = state.copyWith(content: saved, saving: false);
    } catch (error) {
      state = state.copyWith(saving: false, errorMessage: '$error');
      rethrow;
    }
  }
}
