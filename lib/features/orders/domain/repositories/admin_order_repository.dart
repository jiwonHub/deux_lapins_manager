import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';

abstract interface class AdminOrderRepository {
  Future<OrderPageData> fetchPage(OrderQuery query);

  Future<AdminOrderRecord> fetchById(int orderId);

  Future<List<OrderShipment>> fetchShipments(int orderId);

  Future<void> createShipment({
    required int orderId,
    required ShipmentDraft draft,
  });

  Future<void> updateShipment({
    required int shipmentId,
    required String status,
    String? carrier,
    String? trackingNumber,
  });
}