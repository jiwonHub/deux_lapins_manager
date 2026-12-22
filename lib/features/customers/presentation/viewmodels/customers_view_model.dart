import 'dart:async';

import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/customers/domain/models/admin_customer.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CustomersState {
  const CustomersState({
    required this.all,
    this.query = '',
    this.status,
    this.page = 1,
    this.pageSize = 20,
    this.totalItems = 0,
    this.totalPages = 1,
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final List<AdminCustomer> all;
  final String query;
  final String? status;
  final int page;
  final int pageSize;
  final int totalItems;
  final int totalPages;
  final bool loading;
  final bool saving;
  final String? errorMessage;

  List<AdminCustomer> get visible => all;

  CustomersState copyWith({
    List<AdminCustomer>? all,
    String? query,
    String? status,
    bool clearStatus = false,
    int? page,
    int? pageSize,
    int? totalItems,
    int? totalPages,
    bool? loading,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CustomersState(
      all: all ?? this.all,
      query: query ?? this.query,
      status: clearStatus
          ? null
          : status ?? this.status,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      totalItems: totalItems ?? this.totalItems,
      totalPages: totalPages ?? this.totalPages,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      errorMessage: clearError
          ? null
          : errorMessage ?? this.errorMessage,
    );
  }
}

final customersViewModelProvider =
NotifierProvider<CustomersViewModel, CustomersState>(
  CustomersViewModel.new,
);

final customerDetailProvider =
FutureProvider.autoDispose.family<
    AdminCustomer, String>((ref, customerId) {
  final session = ref.watch(
    adminAuthViewModelProvider.select(
          (state) => state.session,
    ),
  );

  if (session == null || session.isExpired) {
    throw StateError('관리자 로그인이 필요합니다.');
  }

  return ref.watch(adminCustomerRepositoryProvider)
      .fetchById(customerId);
});

typedef CustomerOrderQuery = ({
String customerId,
int page,
int size,
});

final customerOrdersProvider =
FutureProvider.autoDispose.family<
    OrderPageData, CustomerOrderQuery>((ref, query) {
  final session = ref.watch(
    adminAuthViewModelProvider.select(
          (state) => state.session,
    ),
  );

  if (session == null || session.isExpired) {
    throw StateError('관리자 로그인이 필요합니다.');
  }

  return ref.watch(adminCustomerRepositoryProvider)
      .fetchOrders(
    customerId: query.customerId,
    page: query.page,
    size: query.size,
  );
});

class CustomersViewModel extends Notifier<CustomersState> {
  Timer? _searchTimer;
  int _generation = 0;
  int _requestVersion = 0;

  @override
  CustomersState build() {
    final session = ref.watch(
      adminAuthViewModelProvider.select(
            (state) => state.session,
      ),
    );

    final generation = ++_generation;
    _requestVersion++;

    _searchTimer?.cancel();

    ref.onDispose(() {
      _generation++;
      _requestVersion++;
      _searchTimer?.cancel();
    });

    if (session != null && !session.isExpired) {
      Future<void>.microtask(() async {
        if (generation != _generation) return;

        await refresh();
      });

      return const CustomersState(
        all: [],
        loading: true,
      );
    }

    return const CustomersState(all: []);
  }

  Future<void> refresh() async {
    if (state.saving) return;

    _searchTimer?.cancel();

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) return;

    final version = ++_requestVersion;
    final generation = _generation;

    final query = state.query;
    final status = state.status;
    final page = state.page;
    final pageSize = state.pageSize;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final result = await ref
          .read(adminCustomerRepositoryProvider)
          .fetchPage(
        page: page - 1,
        size: pageSize,
        keyword: query,
        status: status,
      );

      if (version != _requestVersion ||
          generation != _generation) {
        return;
      }

      final totalPages =
      result.totalPages < 1 ? 1 : result.totalPages;

      if (page > totalPages) {
        state = state.copyWith(
          page: totalPages,
          totalItems: result.totalElements,
          totalPages: totalPages,
        );

        await refresh();
        return;
      }

      state = state.copyWith(
        all: result.customers,
        totalItems: result.totalElements,
        totalPages: totalPages,
        loading: false,
      );
    } catch (error) {
      if (version != _requestVersion ||
          generation != _generation) {
        return;
      }

      state = state.copyWith(
        all: [],
        loading: false,
        errorMessage: '$error',
      );
    }
  }

  void search(String value) {
    if (state.saving) return;

    _searchTimer?.cancel();
    _requestVersion++;

    state = state.copyWith(
      query: value,
      page: 1,
      loading: true,
      clearError: true,
    );

    _searchTimer = Timer(
      const Duration(milliseconds: 300),
          () => unawaited(refresh()),
    );
  }

  void selectStatus(String? value) {
    if (state.saving) return;

    state = state.copyWith(
      status: value,
      clearStatus: value == null,
      page: 1,
    );

    unawaited(refresh());
  }

  void setPage(int page) {
    if (state.loading ||
        state.saving ||
        page < 1 ||
        page > state.totalPages) {
      return;
    }

    state = state.copyWith(page: page);
    unawaited(refresh());
  }

  void setPageSize(int size) {
    if (state.saving) return;

    state = state.copyWith(
      page: 1,
      pageSize: size,
    );

    unawaited(refresh());
  }

  Future<void> changeStatus({
    required String customerId,
    required String status,
  }) async {
    if (state.saving) {
      throw StateError('다른 회원 요청이 진행 중입니다.');
    }

    final generation = _generation;

    _searchTimer?.cancel();
    _requestVersion++;

    state = state.copyWith(
      saving: true,
      loading: false,
      clearError: true,
    );

    try {
      await ref.read(adminCustomerRepositoryProvider)
          .changeStatus(
        customerId: customerId,
        status: status,
      );

      if (generation != _generation) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }

      ref.invalidate(customerDetailProvider(customerId));
    } finally {
      if (generation == _generation) {
        state = state.copyWith(saving: false);
      }
    }

    if (generation == _generation) {
      await refresh();
    }
  }
}