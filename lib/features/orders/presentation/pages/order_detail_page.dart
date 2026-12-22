import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins_manager/features/orders/presentation/widgets/shipment_editor_dialog.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
  });

  final String orderId;

  @override
  ConsumerState<OrderDetailPage> createState() =>
      _OrderDetailPageState();
}

class _OrderDetailPageState
    extends ConsumerState<OrderDetailPage> {
  bool _busy = false;

  Future<void> _run(
      Future<void> Function() action,
      ) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await action();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _createShipment(
      OrderDetails details,
      ) async {
    if (_busy) return;

    final draft = await showDialog<ShipmentDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ShipmentEditorDialog(
        details: details,
      ),
    );

    if (!mounted || draft == null) return;

    await _run(() {
      return ref.read(
        orderDetailsProvider(
          details.order.id,
        ).notifier,
      ).createShipment(draft);
    });
  }

  Future<void> _advanceShipment(
      OrderDetails details,
      OrderShipment shipment,
      ) async {
    if (_busy) return;

    String? carrier;
    String? trackingNumber;

    if (shipment.status == 'ready') {
      final draft = await showDialog<ShipmentDraft>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ShipmentEditorDialog(
          details: details,
          shipment: shipment,
        ),
      );

      if (!mounted || draft == null) return;

      carrier = draft.carrier;
      trackingNumber = draft.trackingNumber;
    } else if (shipment.status == 'shipped') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('배송 완료 처리'),
          content: Text(
            '송장 ${shipment.trackingNumber ?? shipment.id}의 '
                '배송을 완료 처리하시겠습니까?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(true),
              child: const Text('완료 처리'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;
    } else {
      return;
    }

    await _run(() {
      return ref.read(
        orderDetailsProvider(
          details.order.id,
        ).notifier,
      ).advanceShipment(
        shipmentId: shipment.id,
        carrier: carrier,
        trackingNumber: trackingNumber,
      );
    });
  }

  Widget _card(
      String index,
      String title,
      List<Widget> children,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(
          color: AdminTheme.line,
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            index,
            style: AdminTypography.label(
              fontSize: 9,
              color: AdminTheme.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: AdminTypography.serif(
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: AdminTypography.label(
                fontSize: 9,
                color: AdminTheme.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AdminTypography.body(
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemsCard(OrderDetails details) {
    return _card(
      '02.',
      '구매 상품',
      [
        for (final item in details.order.items)
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: 14,
            ),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AdminTheme.line,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: AdminTypography.serif(
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.productCode,
                        style: AdminTypography.label(
                          color: AdminTheme.muted,
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment:
                        WrapCrossAlignment.center,
                        children: [
                          ProductColorBadge(
                            colorName: item.colorName,
                          ),
                          Text(
                            '${item.sizeName} / '
                                '${item.quantity}개',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '미배정 수량: '
                            '${remainingOrderQuantity(
                          item,
                          details.shipments,
                        )}개',
                        style: AdminTypography.body(
                          color: AdminTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(formatWon(item.lineAmount)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _shipmentCard(
      OrderDetails details,
      OrderShipment shipment,
      ) {
    final orderItems = {
      for (final item in details.order.items)
        item.id: item,
    };

    final canAdvance =
        !_busy &&
            details.order.paymentStatus == 'paid' &&
            details.order.orderStatus != 'cancelled' &&
            shipment.claimId == null &&
            const {
              'ready',
              'shipped',
            }.contains(shipment.status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '송장 #${shipment.id}',
                  style: AdminTypography.body(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                OrderLabels.shipment(
                  shipment.status,
                ),
                style: AdminTypography.body(
                  color: shipment.status == 'delivered'
                      ? AdminTheme.success
                      : AdminTheme.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _row(
            '택배사',
            shipment.carrier ?? '-',
          ),
          _row(
            '송장번호',
            shipment.trackingNumber ?? '-',
          ),
          if (shipment.claimId != null)
            _row(
              '교환 재발송',
              '클레임 #${shipment.claimId}',
            ),
          const Divider(),
          const SizedBox(height: 8),
          for (final line in shipment.items)
            Padding(
              padding: const EdgeInsets.only(
                bottom: 8,
              ),
              child: Text(
                '${orderItems[line.orderItemId]?.productName
                    ?? '주문 상품 #${line.orderItemId}'}'
                    ' / ${line.quantity}개',
                style: AdminTypography.body(
                  fontSize: 12,
                ),
              ),
            ),
          if (canAdvance) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () =>
                    _advanceShipment(
                      details,
                      shipment,
                    ),
                child: Text(
                  shipment.status == 'ready'
                      ? '발송 처리'
                      : '배송 완료 처리',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _shippingCard(OrderDetails details) {
    final hasRemaining =
    details.order.items.any((item) {
      return remainingOrderQuantity(
        item,
        details.shipments,
      ) > 0;
    });

    return _card(
      '04.',
      '배송 정보',
      [
        _row(
          '주문 상태',
          OrderLabels.order(
            details.order.orderStatus,
          ),
        ),
        if (details.shipments.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 16,
            ),
            child: Text(
              '등록된 송장이 없습니다.',
              style: TextStyle(
                color: AdminTheme.muted,
              ),
            ),
          ),
        for (final shipment in details.shipments)
          _shipmentCard(
            details,
            shipment,
          ),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: !_busy &&
                details.order.canCreateShipment &&
                hasRemaining
                ? () => _createShipment(details)
                : null,
            icon: const Icon(
              Icons.add,
              size: 16,
            ),
            label: Text(
              _busy
                  ? '처리 중...'
                  : '송장 등록',
            ),
          ),
        ),
        if (!hasRemaining)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              '모든 주문 수량이 송장에 배정되었습니다.',
              style: TextStyle(
                color: AdminTheme.muted,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDetails(OrderDetails details) {
    final order = details.order;

    return LayoutBuilder(
      builder: (context, constraints) {
        final two = constraints.maxWidth >= 980;

        final left = Column(
          children: [
            _card('01.', '주문 정보', [
              _row('주문번호', order.orderNumber),
              _row(
                '주문일',
                formatDate(order.orderedAt),
              ),
              _row('구매자', order.customerName),
              _row('연락처', order.phone),
              _row('수령인', order.recipientName),
              _row('수령인 연락처', order.recipientPhone),
              _row('배송지', order.address),
              _row(
                '배송 메모',
                order.deliveryMemo ?? '-',
              ),
            ]),
            const SizedBox(height: 16),
            _itemsCard(details),
            const SizedBox(height: 16),
            _card('03.', '결제 정보', [
              _row(
                '상품금액',
                formatWon(order.productAmount),
              ),
              _row(
                '할인금액',
                formatWon(order.discountAmount),
              ),
              _row(
                '배송비',
                formatWon(order.shippingFee),
              ),
              _row(
                '도서산간비',
                formatWon(order.remoteAreaFee),
              ),
              const Divider(),
              const SizedBox(height: 10),
              _row(
                '결제금액',
                formatWon(order.totalAmount),
              ),
              _row(
                '결제상태',
                OrderLabels.payment(
                  order.paymentStatus,
                ),
              ),
            ]),
          ],
        );

        final right = Column(
          children: [
            _shippingCard(details),
            const SizedBox(height: 16),
            _card('05.', '관리자 메모', [
              Text(
                order.adminMemo?.trim().isNotEmpty == true
                    ? order.adminMemo!
                    : '등록된 메모가 없습니다.',
              ),
            ]),
          ],
        );

        if (!two) {
          return Column(
            children: [
              left,
              const SizedBox(height: 16),
              right,
            ],
          );
        }

        return Row(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: left),
            const SizedBox(width: 18),
            Expanded(child: right),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse(widget.orderId);

    if (id == null || id <= 0) {
      return Center(
        child: OutlinedButton(
          onPressed: () =>
              context.go(AdminRoutePath.orders),
          child: const Text(
            '올바르지 않은 주문 ID · 목록으로',
          ),
        ),
      );
    }

    final provider = orderDetailsProvider(id);
    final state = ref.watch(provider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        32, 34, 32, 70,
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '판매 관리 / 주문 상세',
            title:
            state.asData?.value.order.orderNumber
                ?? '주문 상세',
            description:
            '주문자, 상품, 결제와 배송 정보를 확인합니다.',
            trailing: OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => context.go(
                AdminRoutePath.orders,
              ),
              icon: const Icon(
                Icons.arrow_back,
                size: 14,
              ),
              label: const Text('주문 목록'),
            ),
          ),
          const SizedBox(height: 30),
          state.when(
            skipLoadingOnRefresh: true,
            loading: () => const SizedBox(
              height: 280,
              child: Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AdminTheme.text,
                  ),
                ),
              ),
            ),
            error: (error, _) => Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  '$error',
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => ref.invalidate(provider),
                  child: const Text('다시 조회'),
                ),
              ],
            ),
            data: _buildDetails,
          ),
        ],
      ),
    );
  }
}