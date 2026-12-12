import '../../domain/entities/session_entity.dart';

class SessionModel extends SessionEntity {
  const SessionModel({required super.token, required super.expiresAt});

  /// `null` se faltar algum campo ou a data for inválida.
  static SessionModel? fromJson(Object? json) {
    if (json case {
      'token': final String token,
      'expiresAt': final String expiresAt,
    }) {
      final date = DateTime.tryParse(expiresAt);
      if (date != null) return SessionModel(token: token, expiresAt: date);
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };
}
