import '../models/admin_customer.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';

typedef CustomerPageData = ({
List<AdminCustomer> customers,
int totalElements,
int totalPages,
});

abstract interface class AdminCustomerRepository {
  Future<CustomerPageData> fetchPage({
    required int page,
    required int size,
    String? keyword,
    String? status,
  });

  Future<AdminCustomer> fetchById(String customerId);

  Future<OrderPageData> fetchOrders({
    required String customerId,
    required int page,
    required int size,
  });

  Future<AdminCustomer> changeStatus({
    required String customerId,
    required String status,
  });
}