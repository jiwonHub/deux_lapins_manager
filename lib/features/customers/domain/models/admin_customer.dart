class AdminCustomer {
  const AdminCustomer({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.address,
    this.orderCount,
    this.totalSpent,
    required this.joinedAt,
    this.nickname,
    this.status,
    this.emailVerified,
    this.withdrawnAt,
    this.lastLoginAt,
    this.loginMethods = const [],
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String? address;
  final int? orderCount;
  final int? totalSpent;
  final DateTime? joinedAt;

  final String? nickname;
  final String? status;
  final bool? emailVerified;
  final DateTime? withdrawnAt;
  final DateTime? lastLoginAt;

  final List<({
  String provider,
  DateTime? lastLoginAt,
  })> loginMethods;

  String get statusLabel => switch (status) {
    'active' => '정상',
    'suspended' => '이용 정지',
    'withdrawn' => '탈퇴',
    _ => '미확인',
  };
}
