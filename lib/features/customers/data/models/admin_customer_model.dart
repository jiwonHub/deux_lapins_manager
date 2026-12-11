import '../../domain/models/admin_customer.dart';

abstract final class AdminCustomerModel {
  static DateTime? _date(Object? value) {
    if (value == null) return null;

    return DateTime.tryParse(value.toString())?.toLocal();
  }

  static AdminCustomer fromJson(Map<String, dynamic> json) {
    final status = json['status'];

    if (!const {
      'active',
      'suspended',
      'withdrawn',
    }.contains(status)) {
      throw const FormatException(
        '알 수 없는 회원 상태입니다.',
      );
    }

    final methods = json['loginMethods'];

    return AdminCustomer(
      id: (json['id'] as int).toString(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      nickname: json['nickname'] as String?,
      status: status as String,
      emailVerified: json['emailVerified'] as bool,
      joinedAt: _date(json['createdAt']),
      withdrawnAt: _date(json['withdrawnAt']),
      lastLoginAt: _date(json['lastLoginAt']),
      loginMethods: methods is List
          ? methods.map((item) {
        final data =
        Map<String, dynamic>.from(item as Map);

        return (
        provider: data['provider'] as String,
        lastLoginAt: _date(data['lastLoginAt']),
        );
      }).toList()
          : const [],
    );
  }
}