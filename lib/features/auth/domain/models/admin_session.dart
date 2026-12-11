class AdminSession {
  AdminSession({
    required String accessToken,
    required String refreshToken,
    required this.name,
    required DateTime expiresAt,
  }) : _accessToken = accessToken,
        _refreshToken = refreshToken,
        _expiresAt = expiresAt,
        _refreshExpiresAt =
        DateTime.now().add(const Duration(days: 14));

  String _accessToken;
  String _refreshToken;
  DateTime _expiresAt;
  DateTime _refreshExpiresAt;

  final String name;

  String get accessToken => _accessToken;
  String get refreshToken => _refreshToken;
  DateTime get expiresAt => _expiresAt;

  // 기존 ViewModel에서 사용하는 세션 유효성 기준
  bool get isExpired =>
      !DateTime.now().isBefore(_refreshExpiresAt);

  bool get isAccessExpired =>
      !DateTime.now().isBefore(_expiresAt);

  bool get needsRefresh =>
      !_expiresAt.isAfter(
        DateTime.now().add(const Duration(seconds: 60)),
      );

  void updateTokens(AdminSession renewed) {
    _accessToken = renewed.accessToken;
    _refreshToken = renewed.refreshToken;
    _expiresAt = renewed.expiresAt;
    _refreshExpiresAt = renewed._refreshExpiresAt;
  }
}