import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/orders/data/models/admin_order_record_model.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';

import '../../domain/models/admin_customer.dart';
import '../../domain/repositories/admin_customer_repository.dart';
import '../models/admin_customer_model.dart';

class AdminCustomerRepositoryImpl
    implements AdminCustomerRepository {
  AdminCustomerRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/users';

  Map<String, dynamic> _object(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        '회원 응답 형식이 올바르지 않습니다.',
      );
    }

    return Map<String, dynamic>.from(value);
  }

  List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) {
      throw const FormatException(
        '회원 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    return value.map(_object).toList();
  }

  String _memberPath(String customerId) {
    final id = int.tryParse(customerId);

    if (id == null || id <= 0) {
      throw const FormatException(
        '올바르지 않은 회원 ID입니다.',
      );
    }

    return '$_path/$id';
  }

  @override
  Future<CustomerPageData> fetchPage({
    required int page,
    required int size,
    String? keyword,
    String? status,
  }) async {
    final response = await _client.request(
      'GET',
      _path,
      query: {
        'page': '$page',
        'size': '$size',
        if (keyword != null &&
            keyword.trim().isNotEmpty)
          'keyword': keyword.trim(),
        if (status != null)
          'status': status,
      },
    );

    final meta = _object(response['meta']);

    return (
    customers: _list(response['data'])
        .map(AdminCustomerModel.fromJson)
        .toList(),
    totalElements: meta['totalElements'] as int,
    totalPages: meta['totalPages'] as int,
    );
  }

  @override
  Future<AdminCustomer> fetchById(
      String customerId,
      ) async {
    final response = await _client.request(
      'GET',
      _memberPath(customerId),
    );

    final customer = AdminCustomerModel.fromJson(
      _object(response['data']),
    );

    if (customer.id != customerId) {
      throw const FormatException(
        '조회된 회원 ID가 일치하지 않습니다.',
      );
    }

    return customer;
  }

  @override
  Future<OrderPageData> fetchOrders({
    required String customerId,
    required int page,
    required int size,
  }) async {
    final response = await _client.request(
      'GET',
      '${_memberPath(customerId)}/orders',
      query: {
        'page': '$page',
        'size': '$size',
      },
    );

    final meta = _object(response['meta']);

    final orders = _list(response['data'])
        .map(AdminOrderRecordModel.fromJson)
        .toList();

    if (orders.any(
          (order) => order.userId.toString() != customerId,
    )) {
      throw const FormatException(
        '다른 회원의 주문이 포함되어 있습니다.',
      );
    }

    return (
    orders: orders,
    totalElements: meta['totalElements'] as int,
    totalPages: meta['totalPages'] as int,
    );
  }

  @override
  Future<AdminCustomer> changeStatus({
    required String customerId,
    required String status,
  }) async {
    if (status != 'active' && status != 'suspended') {
      throw const FormatException(
        '회원 정지 또는 정지 해제만 가능합니다.',
      );
    }

    final response = await _client.request(
      'PATCH',
      '${_memberPath(customerId)}/status',
      body: {'status': status},
    );

    final customer = AdminCustomerModel.fromJson(
      _object(response['data']),
    );

    if (customer.id != customerId ||
        customer.status != status) {
      throw StateError(
        '회원 상태 변경 결과가 요청값과 일치하지 않습니다.',
      );
    }

    return customer;
  }
}