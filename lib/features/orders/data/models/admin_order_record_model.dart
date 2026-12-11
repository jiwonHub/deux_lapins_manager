import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';

abstract final class AdminOrderRecordModel {
  static Map<String, dynamic> object(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        '주문 응답 객체 형식이 올바르지 않습니다.',
      );
    }

    return Map<String, dynamic>.from(value);
  }

  static List<Map<String, dynamic>> list(Object? value) {
    if (value is! List) {
      throw const FormatException(
        '주문 응답 목록 형식이 올바르지 않습니다.',
      );
    }

    return value.map(object).toList();
  }

  static OrderLine orderLine(Map<String, dynamic> json) {
    return (
    id: json['id'] as int,
    variantId: json['variantId'] as int,
    productName: json['productName'] as String,
    productCode: json['productCode'] as String,
    colorName: json['colorName'] as String,
    sizeName: json['sizeName'] as String,
    imageUrl: json['imageUrl'] as String?,
    quantity: json['quantity'] as int,
    unitPrice: json['unitPrice'] as int,
    lineAmount: json['lineAmount'] as int,
    );
  }

  static AdminOrderRecord fromJson(
      Map<String, dynamic> json,
      ) {
    final order = object(json['order']);

    final address = [
      order['recipientPostcode'],
      order['recipientAddress'],
      order['recipientDetailAddress'],
    ].whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(' ');

    return AdminOrderRecord(
      id: json['id'] as int,
      userId: json['userId'] as int,
      orderNumber: order['orderNumber'] as String,
      customerName: order['customerName'] as String,
      phone: order['phone'] as String,
      recipientName: order['recipientName'] as String,
      recipientPhone: order['recipientPhone'] as String,
      address: address,
      deliveryMemo: order['deliveryMemo'] as String?,
      adminMemo: json['adminMemo'] as String?,
      productAmount: order['productAmount'] as int,
      discountAmount: order['discountAmount'] as int,
      shippingFee: order['shippingFee'] as int,
      remoteAreaFee: order['remoteAreaFee'] as int,
      totalAmount: order['totalAmount'] as int,
      paymentStatus: order['paymentStatus'] as String,
      orderStatus: order['orderStatus'] as String,
      orderedAt: DateTime.parse(
        order['orderedAt'] as String,
      ).toLocal(),
      items: list(order['items'])
          .map(orderLine)
          .toList(),
    );
  }

  static OrderShipment shipment(
      Map<String, dynamic> json,
      ) {
    return (
    id: json['id'] as int,
    orderId: json['orderId'] as int,
    claimId: json['claimId'] as int?,
    carrier: json['carrier'] as String?,
    trackingNumber: json['trackingNumber'] as String?,
    status: json['status'] as String,
    items: list(json['items']).map((item) {
      return (
      orderItemId: item['orderItemId'] as int,
      quantity: item['quantity'] as int,
      );
    }).toList(),
    );
  }
}