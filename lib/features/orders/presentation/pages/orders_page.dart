import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_pagination.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() =>
      _OrdersPageState();
}

class _OrdersPageState
    extends ConsumerState<OrdersPage> {
  int _page = 1;
  int _pageSize = 20;

  String? _status;
  String _query = '';

  OrderQuery get _request => (
  page: _page - 1,
  size: _pageSize,
  status: _status,
  );

  void _selectStatus(String? status) {
    if (_status == status) return;

    setState(() {
      _status = status;
      _page = 1;
    });
  }

  Widget _filter(
      String label,
      bool selected,
      VoidCallback onTap,
      ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected
                  ? AdminTheme.text
                  : Colors.transparent,
            ),
          ),
        ),
        child: Text(
          label,
          style: AdminTypography.label(
            fontSize: 9,
            color: selected
                ? AdminTheme.text
                : AdminTheme.muted,
            fontWeight: selected
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildTable(OrderPageData data) {
    final query = _query.trim().toLowerCase();

    final orders = data.orders.where((order) {
      return query.isEmpty ||
          order.orderNumber.toLowerCase().contains(query) ||
          order.customerName.toLowerCase().contains(query) ||
          order.phone.contains(query);
    }).toList();

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (orders.isEmpty)
            const SizedBox(
              height: 180,
              child: Center(
                child: Text('표시할 주문이 없습니다.'),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth,
                    ),
                    child: DataTable(
                      headingRowColor:
                      const WidgetStatePropertyAll(
                        AdminTheme.surface,
                      ),
                      dataRowMinHeight: 64,
                      dataRowMaxHeight: 64,
                      columns: const [
                        DataColumn(label: Text('주문번호')),
                        DataColumn(label: Text('구매자')),
                        DataColumn(label: Text('상품수')),
                        DataColumn(label: Text('결제금액')),
                        DataColumn(label: Text('결제상태')),
                        DataColumn(label: Text('주문상태')),
                        DataColumn(label: Text('주문일')),
                        DataColumn(label: Text('관리')),
                      ],
                      rows: orders.map((order) {
                        return DataRow(
                          key: ValueKey(order.id),
                          cells: [
                            DataCell(Text(order.orderNumber)),
                            DataCell(Text(order.customerName)),
                            DataCell(Text('${order.itemCount}')),
                            DataCell(
                              Text(formatWon(order.totalAmount)),
                            ),
                            DataCell(
                              StatusBadge(
                                text: OrderLabels.payment(
                                  order.paymentStatus,
                                ),
                                tone: switch (order.paymentStatus) {
                                  'paid' => StatusBadgeTone.success,
                                  'pending' => StatusBadgeTone.warning,
                                  'cancelled' => StatusBadgeTone.danger,
                                  _ => StatusBadgeTone.info,
                                },
                              ),
                            ),
                            DataCell(
                              StatusBadge(
                                text: OrderLabels.order(
                                  order.orderStatus,
                                ),
                                tone: switch (order.orderStatus) {
                                  'cancelled' => StatusBadgeTone.danger,
                                  'preparing' => StatusBadgeTone.warning,
                                  'shipped' ||
                                  'partially_shipped' =>
                                  StatusBadgeTone.purple,
                                  'delivered' ||
                                  'confirmed' =>
                                  StatusBadgeTone.success,
                                  _ => StatusBadgeTone.info,
                                },
                              ),
                            ),
                            DataCell(
                              Text(formatDate(order.orderedAt)),
                            ),
                            DataCell(
                              TextButton(
                                onPressed: () => context.go(
                                  AdminRoutePath.orderDetail(
                                    '${order.id}',
                                  ),
                                ),
                                child: const Text('상세'),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          AdminPagination(
            totalItems: data.totalElements,
            currentPage: _page,
            pageSize: _pageSize,
            onPageChanged: (value) {
              setState(() => _page = value);
            },
            onPageSizeChanged: (value) {
              setState(() {
                _pageSize = value;
                _page = 1;
              });
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = orderListProvider(_request);
    final state = ref.watch(provider);

    const normalBorder = OutlineInputBorder(
      borderSide: BorderSide(
        color: AdminTheme.line,
        width: 1,
      ),
    );

    const focusedBorder = OutlineInputBorder(
      borderSide: BorderSide(
        color: AdminTheme.text,
        width: 1,
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        32, 34, 32, 70,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '판매 관리 / 주문',
            title: '주문 관리',
            description:
            '주문상태, 배송처리와 송장번호를 관리합니다.',
            trailing: OutlinedButton.icon(
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(provider),
              icon: const Icon(
                Icons.refresh,
                size: 16,
              ),
              label: Text(
                state.isLoading
                    ? '조회 중...'
                    : '새로고침',
              ),
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment:
            WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  onChanged: (value) {
                    setState(() => _query = value);
                  },
                  decoration: const InputDecoration(
                    hintText: '현재 페이지 내 주문 검색',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 17,
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    border: normalBorder,
                    enabledBorder: normalBorder,
                    focusedBorder: focusedBorder,
                    disabledBorder: normalBorder,
                  ),
                ),
              ),
              _filter(
                '전체',
                _status == null,
                    () => _selectStatus(null),
              ),
              for (final status in OrderLabels.statuses)
                _filter(
                  OrderLabels.order(status),
                  _status == status,
                      () => _selectStatus(status),
                ),
            ],
          ),
          const SizedBox(height: 20),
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
            error: (error, _) => Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    '주문 조회 실패: $error',
                    style: const TextStyle(
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        ref.invalidate(provider),
                    child: const Text('다시 조회'),
                  ),
                ],
              ),
            ),
            data: _buildTable,
          ),
        ],
      ),
    );
  }
}