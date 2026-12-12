class SessionEntity {
  final String token;
  final DateTime expiresAt;

  const SessionEntity({required this.token, required this.expiresAt});

  bool isValidAt(DateTime now) => now.isBefore(expiresAt);
}
