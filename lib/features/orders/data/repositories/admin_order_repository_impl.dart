import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/orders/data/models/admin_order_record_model.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/orders/domain/repositories/admin_order_repository.dart';

class AdminOrderRepositoryImpl
    implements AdminOrderRepository {
  AdminOrderRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/orders';

  @override
  Future<OrderPageData> fetchPage(
      OrderQuery query,
      ) async {
    final response = await _client.request(
      'GET',
      _path,
      query: {
        'page': '${query.page}',
        'size': '${query.size}',
        if (query.status != null)
          'status': query.status!,
      },
    );

    final meta = AdminOrderRecordModel.object(
      response['meta'],
    );

    final orders = AdminOrderRecordModel
        .list(response['data'])
        .map(AdminOrderRecordModel.fromJson)
        .toList();

    return (
    orders: orders,
    totalElements: meta['totalElements'] as int,
    totalPages: meta['totalPages'] as int,
    );
  }

  @override
  Future<AdminOrderRecord> fetchById(
      int orderId,
      ) async {
    final response = await _client.request(
      'GET',
      '$_path/$orderId',
    );

    final order = AdminOrderRecordModel.fromJson(
      AdminOrderRecordModel.object(response['data']),
    );

    if (order.id != orderId) {
      throw const FormatException(
        '조회된 주문 ID가 일치하지 않습니다.',
      );
    }

    return order;
  }

  @override
  Future<List<OrderShipment>> fetchShipments(
      int orderId,
      ) async {
    final response = await _client.request(
      'GET',
      '$_path/$orderId/shipments',
    );

    final shipments = AdminOrderRecordModel
        .list(response['data'])
        .map(AdminOrderRecordModel.shipment)
        .toList();

    if (shipments.any(
          (shipment) => shipment.orderId != orderId,
    )) {
      throw const FormatException(
        '다른 주문의 송장 정보가 포함되어 있습니다.',
      );
    }

    return shipments;
  }

  @override
  Future<void> createShipment({
    required int orderId,
    required ShipmentDraft draft,
  }) async {
    await _client.request(
      'POST',
      '$_path/$orderId/shipments',
      body: {
        'carrier': draft.carrier,
        'trackingNumber': draft.trackingNumber,
        'items': draft.items.map((item) {
          return {
            'orderItemId': item.orderItemId,
            'quantity': item.quantity,
          };
        }).toList(),
      },
    );
  }

  @override
  Future<void> updateShipment({
    required int shipmentId,
    required String status,
    String? carrier,
    String? trackingNumber,
  }) async {
    await _client.request(
      'PATCH',
      '/admin/shipments/$shipmentId',
      body: {
        'status': status,
        if (carrier != null) 'carrier': carrier,
        if (trackingNumber != null)
          'trackingNumber': trackingNumber,
      },
    );
  }
}