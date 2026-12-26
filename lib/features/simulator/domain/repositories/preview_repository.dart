import '../entities/preview_token_entity.dart';

abstract class PreviewRepository {
  /// Gera um token novo (`POST /admin/preview-token`).
  Future<PreviewTokenEntity> createToken();
}
