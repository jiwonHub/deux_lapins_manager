import 'dart:math';

import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';

typedef PendingStockAdjustment = ({
String movementType,
int delta,
String? reason,
String key,
});

class InventoryState {
  const InventoryState({
    required this.sourceRows,
    this.query = '',
    this.onlyLowStock = false,
    this.page = 1,
    this.pageSize = 20,
    this.loading = false,
    this.updating = false,
    this.errorMessage,
  });

  final List<InventoryRow> sourceRows;
  final String query;
  final bool onlyLowStock;
  final int page;
  final int pageSize;
  final bool loading;
  final bool updating;
  final String? errorMessage;

  List<InventoryRow> get rows {
    final normalized = query.trim().toLowerCase();

    return sourceRows.where((row) {
      final matchesQuery = normalized.isEmpty ||
          row.productName.toLowerCase().contains(normalized) ||
          row.sku.toLowerCase().contains(normalized) ||
          row.color.toLowerCase().contains(normalized) ||
          row.size.toLowerCase().contains(normalized);

      final matchesLowStock =
          !onlyLowStock || row.isLowStock;

      return matchesQuery && matchesLowStock;
    }).toList();
  }

  int get soldOutOptionCount =>
      sourceRows.where((row) => row.isSoldOut).length;

  int get lowStockOptionCount =>
      sourceRows.where((row) => row.isLowStock).length;

  int get totalItems => rows.length;

  int get totalPages {
    if (totalItems == 0) return 1;
    return ((totalItems - 1) ~/ pageSize) + 1;
  }

  int get effectivePage {
    if (page < 1) return 1;
    if (page > totalPages) return totalPages;
    return page;
  }

  List<InventoryRow> get pagedRows {
    final items = rows;

    if (items.isEmpty) {
      return const [];
    }

    final start = (effectivePage - 1) * pageSize;
    final end = start + pageSize > items.length
        ? items.length
        : start + pageSize;

    return items.sublist(start, end);
  }

  InventoryState copyWith({
    List<InventoryRow>? sourceRows,
    String? query,
    bool? onlyLowStock,
    int? page,
    int? pageSize,
    bool? loading,
    bool? updating,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InventoryState(
      sourceRows: sourceRows ?? this.sourceRows,
      query: query ?? this.query,
      onlyLowStock: onlyLowStock ?? this.onlyLowStock,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      loading: loading ?? this.loading,
      updating: updating ?? this.updating,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final inventoryViewModelProvider =
    NotifierProvider<InventoryViewModel, InventoryState>(InventoryViewModel.new);

class InventoryViewModel extends Notifier<InventoryState> {
  int _generation = 0;

  final Map<int, PendingStockAdjustment> _pending = {};

  PendingStockAdjustment? pendingAdjustment(int variantId) {
    return _pending[variantId];
  }

  @override
  InventoryState build() {
    final session = ref.watch(
      adminAuthViewModelProvider.select((state) => state.session),
    );

    final generation = ++_generation;

    _pending.clear();

    ref.onDispose(() {
      _generation++;
    });

    if (session != null && !session.isExpired) {
      Future<void>.microtask(() async {
        if (generation != _generation) return;
        await refresh();
      });
    }

    return const InventoryState(sourceRows: []);
  }

  String _createIdempotencyKey() {
    final random = Random.secure();

    final value = List.generate(
      16,
          (_) => random.nextInt(256)
          .toRadixString(16)
          .padLeft(2, '0'),
    ).join();

    return 'stock-$value';
  }

  void search(String value) {
    state = state.copyWith(
      query: value,
      page: 1,
    );
  }

  void toggleLowStockOnly(bool value) {
    state = state.copyWith(
      onlyLowStock: value,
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

  Future<void> refresh() async {
    if (state.loading || state.updating) return;

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) return;

    final generation = _generation;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final rows = await ref
          .read(adminInventoryRepositoryProvider)
          .fetchAll();

      if (generation != _generation) return;

      state = state.copyWith(
        sourceRows: rows,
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

  Future<void> adjustQuantity(
      InventoryRow row, {
        required String movementType,
        required int delta,
        String? reason,
      }) async {
    if (state.updating || state.loading) {
      throw StateError('다른 재고 요청이 진행 중입니다.');
    }

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    final text = reason?.trim();
    final normalizedReason =
    text == null || text.isEmpty ? null : text;

    if (delta == 0 ||
        delta < -2147483648 ||
        delta > 2147483647) {
      throw const FormatException(
        '올바른 변동 수량을 입력해주세요.',
      );
    }

    if (!const {'inbound', 'adjust'}.contains(movementType)) {
      throw const FormatException('올바르지 않은 조정 유형입니다.');
    }

    if (movementType == 'inbound' && delta < 0) {
      throw const FormatException(
        '입고 수량은 양수여야 합니다.',
      );
    }

    if ((normalizedReason?.length ?? 0) > 500) {
      throw const FormatException(
        '조정 사유는 500자 이하여야 합니다.',
      );
    }

    final pending = _pending[row.variantId];

    if (pending != null) {
      if (pending.delta != delta ||
          pending.movementType != movementType ||
          pending.reason != normalizedReason) {
        throw StateError(
          '이전 요청의 결과가 확인되지 않았습니다. '
              '동일한 내용으로 다시 시도해주세요.',
        );
      }
    } else {
      final expected = row.quantity + delta;

      if (expected < 0 || expected > 2147483647) {
        throw const FormatException(
          '조정 후 재고 수량이 허용 범위를 벗어납니다.',
        );
      }
    }

    final adjustment = pending ?? (
    movementType: movementType,
    delta: delta,
    reason: normalizedReason,
    key: _createIdempotencyKey(),
    );

    _pending[row.variantId] = adjustment;

    final generation = _generation;

    state = state.copyWith(
      updating: true,
      clearError: true,
    );

    try {
      final updated = await ref
          .read(adminInventoryRepositoryProvider)
          .adjust(
        row: row,
        movementType: adjustment.movementType,
        quantityDelta: adjustment.delta,
        idempotencyKey: adjustment.key,
        reason: adjustment.reason,
      );

      if (generation != _generation) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }

      _pending.remove(row.variantId);

      state = state.copyWith(
        sourceRows: state.sourceRows.map((item) {
          return item.variantId == updated.variantId
              ? updated
              : item;
        }).toList(),
        updating: false,
      );

      if (pending != null) {
        await refresh();
      }
    } catch (error) {
      if (generation == _generation) {
        if (error is AdminApiException &&
            const {400, 403, 404, 422}.contains(
              error.statusCode,
            )) {
          _pending.remove(row.variantId);
        }

        state = state.copyWith(updating: false);
      }

      rethrow;
    }
  }
}

