import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/claims/domain/models/admin_claim.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef DashboardStockItem = ({
String name,
String sku,
String lineLabel,
int stock,
});

class DashboardState {
  const DashboardState({
    required this.todayOrderCount,
    required this.todaySales,
    required this.preparingCount,
    required this.claimRequestCount,
    required this.unansweredInquiryCount,
    required this.lowStockProductCount,
    required this.recentOrders,
    required this.recentInquiries,
    required this.lowStockProducts,
    this.loading = false,
    this.errorMessage,
  });

  final int todayOrderCount;
  final int todaySales;
  final int preparingCount;
  final int claimRequestCount;
  final int unansweredInquiryCount;
  final int lowStockProductCount;
  final List<AdminOrderRecord> recentOrders;
  final List<AdminInquiry> recentInquiries;
  final List<DashboardStockItem> lowStockProducts;
  final bool loading;
  final String? errorMessage;
}
final dashboardViewModelProvider =
    NotifierProvider<DashboardViewModel, DashboardState>(DashboardViewModel.new);

class DashboardViewModel extends Notifier<DashboardState> {
  bool _refreshing = false;

  @override
  DashboardState build() {
    Future<void>.microtask(refresh);
    return _emptyState(loading: true);
  }

  DashboardState _emptyState({bool loading = false, String? errorMessage}) {
    return DashboardState(
      todayOrderCount: 0,
      todaySales: 0,
      preparingCount: 0,
      claimRequestCount: 0,
      unansweredInquiryCount: 0,
      lowStockProductCount: 0,
      recentOrders: const [],
      recentInquiries: const [],
      lowStockProducts: const [],
      loading: loading,
      errorMessage: errorMessage,
    );
  }

  Future<void> refresh() async {
    if (_refreshing) return;

    _refreshing = true;
    state = _emptyState(loading: true);

    try {
      final results = await Future.wait<Object>([
        _fetchOrders(),
        ref.read(adminClaimRepositoryProvider).fetchAll(),
        ref.read(adminInquiryRepositoryProvider).fetchAll(),
        ref.read(adminInventoryRepositoryProvider).fetchAll(),
      ]);

      state = _calculate(
        orders: results[0] as List<AdminOrderRecord>,
        claims: results[1] as List<AdminClaim>,
        inquiries: results[2] as List<AdminInquiry>,
        inventory: results[3] as List<InventoryRow>,
      );
    } catch (error) {
      state = _emptyState(errorMessage: '$error');
    } finally {
      _refreshing = false;
    }
  }

  Future<List<AdminOrderRecord>> _fetchOrders() async {
    final repository = ref.read(adminOrderRepositoryProvider);
    final orders = <AdminOrderRecord>[];
    final loadedIds = <int>{};

    for (var page = 0; ; page++) {
      final result = await repository.fetchPage((
      page: page,
      size: 100,
      status: null,
      ));

      for (final order in result.orders) {
        if (!loadedIds.add(order.id)) {
          throw const FormatException(
            '주문 목록에 중복 데이터가 있습니다.',
          );
        }

        orders.add(order);
      }

      if (result.orders.isEmpty ||
          page + 1 >= result.totalPages) {
        break;
      }
    }

    orders.sort(
          (a, b) => b.orderedAt.compareTo(a.orderedAt),
    );

    return orders;
  }

  DashboardState _calculate({
    required List<AdminOrderRecord> orders,
    required List<AdminClaim> claims,
    required List<AdminInquiry> inquiries,
    required List<InventoryRow> inventory,
  }) {
    final now = DateTime.now();

    bool isToday(DateTime value) {
      final local = value.toLocal();
      return local.year == now.year && local.month == now.month && local.day == now.day;
    }

    final todayOrders = orders.where((order) => isToday(order.orderedAt)).toList();
    final todaySales = todayOrders
        .where((order) =>
    order.paymentStatus == 'paid' &&
        order.orderStatus != 'cancelled')
        .fold<int>(
      0,
          (sum, order) => sum + order.totalAmount,
    );

    final groupedInventory = <String, List<InventoryRow>>{};

    for (final row in inventory.where((item) => item.active)) {
      groupedInventory.putIfAbsent(
        row.productId,
            () => [],
      ).add(row);
    }

    final lowStock = <DashboardStockItem>[];

    for (final rows in groupedInventory.values) {
      if (!rows.any((row) => row.isLowStock || row.isSoldOut)) {
        continue;
      }

      final product = rows.first;

      lowStock.add((
      name: product.productName,
      sku: product.sku,
      lineLabel: product.lineLabel,
      stock: rows.fold<int>(
        0,
            (sum, row) => sum + row.quantity,
      ),
      ));
    }

    lowStock.sort((a, b) => a.stock.compareTo(b.stock));

    return DashboardState(
      todayOrderCount: todayOrders.length,
      todaySales: todaySales,
      preparingCount: orders
          .where((order) => order.orderStatus == 'preparing')
          .length,
      claimRequestCount: claims
          .where((claim) => claim.type != AdminClaimType.cancel &&
          claim.processStatus != AdminClaimProcessStatus.completed &&
          claim.processStatus != AdminClaimProcessStatus.rejected)
          .length,
      unansweredInquiryCount: inquiries
          .where((inquiry) => inquiry.status == AdminInquiryStatus.unanswered)
          .length,
      lowStockProductCount: lowStock.length,
      recentOrders: orders.take(5).toList(),
      recentInquiries: inquiries.take(5).toList(),
      lowStockProducts: lowStock.take(5).toList(),
    );
  }
}
