import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/orders/domain/repositories/admin_order_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final orderListProvider =
FutureProvider.autoDispose.family<
    OrderPageData,
    OrderQuery>((ref, query) {
  final session = ref.watch(
    adminAuthViewModelProvider.select(
          (state) => state.session,
    ),
  );

  if (session == null || session.isExpired) {
    throw StateError('관리자 로그인이 필요합니다.');
  }

  return ref
      .watch(adminOrderRepositoryProvider)
      .fetchPage(query);
});

final orderDetailsProvider =
AsyncNotifierProvider.autoDispose.family<
    OrderDetailsViewModel,
    OrderDetails,
    int>(
  OrderDetailsViewModel.new,
);

class OrderDetailsViewModel
    extends AutoDisposeFamilyAsyncNotifier<
        OrderDetails,
        int> {
  int _generation = 0;
  bool _saving = false;

  @override
  Future<OrderDetails> build(int orderId) {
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

    return _fetch(
      ref.watch(adminOrderRepositoryProvider),
      orderId,
    );
  }

  Future<OrderDetails> _fetch(
      AdminOrderRepository repository,
      int orderId,
      ) async {
    final results = await Future.wait<Object>([
      repository.fetchById(orderId),
      repository.fetchShipments(orderId),
    ]);

    return (
    order: results[0] as AdminOrderRecord,
    shipments: results[1] as List<OrderShipment>,
    );
  }

  OrderDetails _requireDetails() {
    if (_saving || state.isLoading) {
      throw StateError('다른 주문 요청이 진행 중입니다.');
    }

    final details = state.asData?.value;

    if (details == null) {
      throw StateError('주문 정보를 다시 조회해주세요.');
    }

    final session =
        ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    return details;
  }

  void _validateTracking(
      String carrier,
      String trackingNumber,
      ) {
    if (carrier.trim().isEmpty ||
        carrier.trim().length > 30) {
      throw const FormatException(
        '택배사 코드를 1~30자 이내로 입력해주세요.',
      );
    }

    if (trackingNumber.trim().isEmpty ||
        trackingNumber.trim().length > 50) {
      throw const FormatException(
        '송장번호를 1~50자 이내로 입력해주세요.',
      );
    }
  }

  Future<void> createShipment(
      ShipmentDraft draft,
      ) async {
    final details = _requireDetails();

    if (!details.order.canCreateShipment) {
      throw StateError('송장 등록이 불가능한 주문입니다.');
    }

    _validateTracking(
      draft.carrier,
      draft.trackingNumber,
    );

    if (draft.items.isEmpty) {
      throw const FormatException(
        '발송할 상품을 선택해주세요.',
      );
    }

    final usedIds = <int>{};

    final orderItems = {
      for (final item in details.order.items)
        item.id: item,
    };

    for (final line in draft.items) {
      final item = orderItems[line.orderItemId];

      if (item == null ||
          !usedIds.add(line.orderItemId)) {
        throw const FormatException(
          '올바르지 않거나 중복된 주문 상품입니다.',
        );
      }

      final remaining = remainingOrderQuantity(
        item,
        details.shipments,
      );

      if (line.quantity <= 0 ||
          line.quantity > remaining) {
        throw FormatException(
          '${item.productName}: 발송 가능 수량을 초과했습니다.',
        );
      }
    }

    await _mutate((repository) {
      return repository.createShipment(
        orderId: details.order.id,
        draft: (
        carrier: draft.carrier.trim(),
        trackingNumber: draft.trackingNumber.trim(),
        items: draft.items,
        ),
      );
    });
  }

  Future<void> advanceShipment({
    required int shipmentId,
    String? carrier,
    String? trackingNumber,
  }) async {
    final details = _requireDetails();

    final matching = details.shipments.where(
          (item) => item.id == shipmentId,
    );

    if (matching.isEmpty) {
      throw StateError('송장을 찾을 수 없습니다.');
    }

    final shipment = matching.first;

    if (shipment.claimId != null) {
      throw StateError(
        '교환 재발송 송장은 클레임 관리에서 처리해야 합니다.',
      );
    }

    if (details.order.paymentStatus != 'paid' ||
        details.order.orderStatus == 'cancelled') {
      throw StateError(
        '현재 주문은 배송 처리가 불가능합니다.',
      );
    }

    if (shipment.status == 'ready') {
      final nextCarrier =
      (carrier ?? shipment.carrier ?? '').trim();

      final nextTracking =
      (trackingNumber ?? shipment.trackingNumber ?? '')
          .trim();

      _validateTracking(
        nextCarrier,
        nextTracking,
      );

      await _mutate((repository) {
        return repository.updateShipment(
          shipmentId: shipmentId,
          status: 'shipped',
          carrier: nextCarrier,
          trackingNumber: nextTracking,
        );
      });

      return;
    }

    if (shipment.status == 'shipped') {
      await _mutate((repository) {
        return repository.updateShipment(
          shipmentId: shipmentId,
          status: 'delivered',
        );
      });

      return;
    }

    throw StateError('변경할 수 없는 송장 상태입니다.');
  }

  Future<void> _mutate(
      Future<void> Function(
          AdminOrderRepository repository,
          ) action,
      ) async {
    _requireDetails();

    final generation = _generation;
    final repository =
    ref.read(adminOrderRepositoryProvider);

    final orderId = arg;

    _saving = true;
    var requestCompleted = false;

    try {
      await action(repository);
      requestCompleted = true;

      if (generation != _generation) return;

      final details = await _fetch(
        repository,
        orderId,
      );

      if (generation != _generation) return;

      state = AsyncData(details);
    } catch (error, stackTrace) {
      if (generation != _generation) return;

      final failure = StateError(
        requestCompleted
            ? '저장은 완료됐지만 최신 주문 조회에 실패했습니다. '
            '다시 조회해주세요: $error'
            : '배송 처리 요청 실패: $error\n'
            '중복 등록 방지를 위해 실제 송장 목록을 '
            '다시 확인해주세요.',
      );

      state = AsyncError(failure, stackTrace);

      throw failure;
    } finally {
      if (generation == _generation) {
        _saving = false;

        ref.invalidate(orderListProvider);
      }
    }
  }
}