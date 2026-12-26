import '../../domain/entities/preview_token_entity.dart';

class PreviewTokenModel extends PreviewTokenEntity {
  const PreviewTokenModel({required super.token, required super.expiresAt});

  /// `null` se a resposta não tiver o formato esperado.
  static PreviewTokenModel? fromJson(Object? json) {
    if (json case {
      'token': final String token,
      'expiresAt': final String expiresAt,
    }) {
      final expires = DateTime.tryParse(expiresAt);
      if (token.isEmpty || expires == null) return null;
      return PreviewTokenModel(token: token, expiresAt: expires);
    }
    return null;
  }
}
