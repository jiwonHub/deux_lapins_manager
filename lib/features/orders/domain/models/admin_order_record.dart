typedef OrderLine = ({
int id,
int variantId,
String productName,
String productCode,
String colorName,
String sizeName,
String? imageUrl,
int quantity,
int unitPrice,
int lineAmount,
});

typedef ShipmentLine = ({
int orderItemId,
int quantity,
});

typedef OrderShipment = ({
int id,
int orderId,
int? claimId,
String? carrier,
String? trackingNumber,
String status,
List<ShipmentLine> items,
});

typedef OrderQuery = ({
int page,
int size,
String? status,
});

typedef OrderPageData = ({
List<AdminOrderRecord> orders,
int totalElements,
int totalPages,
});

typedef OrderDetails = ({
AdminOrderRecord order,
List<OrderShipment> shipments,
});

typedef ShipmentDraft = ({
String carrier,
String trackingNumber,
List<ShipmentLine> items,
});

class AdminOrderRecord {
  const AdminOrderRecord({
    required this.id,
    required this.userId,
    required this.orderNumber,
    required this.customerName,
    required this.phone,
    required this.recipientName,
    required this.recipientPhone,
    required this.address,
    required this.deliveryMemo,
    required this.adminMemo,
    required this.productAmount,
    required this.discountAmount,
    required this.shippingFee,
    required this.remoteAreaFee,
    required this.totalAmount,
    required this.paymentStatus,
    required this.orderStatus,
    required this.orderedAt,
    required this.items,
  });

  final int id;
  final int userId;
  final String orderNumber;
  final String customerName;
  final String phone;
  final String recipientName;
  final String recipientPhone;
  final String address;
  final String? deliveryMemo;
  final String? adminMemo;

  final int productAmount;
  final int discountAmount;
  final int shippingFee;
  final int remoteAreaFee;
  final int totalAmount;

  final String paymentStatus;
  final String orderStatus;
  final DateTime orderedAt;
  final List<OrderLine> items;

  int get itemCount => items.fold(
    0,
        (sum, item) => sum + item.quantity,
  );

  bool get canCreateShipment =>
      paymentStatus == 'paid' &&
          const {
            'ordered',
            'preparing',
            'partially_shipped',
          }.contains(orderStatus);
}

abstract final class OrderLabels {
  static const statuses = [
    'ordered',
    'preparing',
    'partially_shipped',
    'shipped',
    'delivered',
    'confirmed',
    'cancelled',
  ];

  static String order(String status) => switch (status) {
    'ordered' => '주문 접수',
    'preparing' => '상품 준비중',
    'partially_shipped' => '부분 배송',
    'shipped' => '배송중',
    'delivered' => '배송 완료',
    'confirmed' => '구매 확정',
    'cancelled' => '주문 취소',
    _ => status,
  };

  static String payment(String status) => switch (status) {
    'pending' => '결제 대기',
    'paid' => '결제 완료',
    'cancelled' => '결제 취소',
    'refunded' => '환불 완료',
    _ => status,
  };

  static String shipment(String status) => switch (status) {
    'ready' => '발송 준비',
    'shipped' => '배송중',
    'delivered' => '배송 완료',
    'returned' => '반송 완료',
    _ => status,
  };
}

int remainingOrderQuantity(
    OrderLine item,
    List<OrderShipment> shipments,
    ) {
  var assigned = 0;

  for (final shipment in shipments) {
    if (shipment.claimId != null) continue;

    for (final line in shipment.items) {
      if (line.orderItemId == item.id) {
        assigned += line.quantity;
      }
    }
  }

  final remaining = item.quantity - assigned;

  return remaining < 0 ? 0 : remaining;
}