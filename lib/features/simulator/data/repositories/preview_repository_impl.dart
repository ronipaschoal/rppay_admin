import '../../../../core/network/api_client.dart';
import '../../domain/entities/preview_token_entity.dart';
import '../../domain/repositories/preview_repository.dart';
import '../models/preview_token_model.dart';

class PreviewRepositoryImpl implements PreviewRepository {
  final ApiClient api;

  PreviewRepositoryImpl({required this.api});

  // Corpo `{}`: o ModSecurity da hospedagem recusa POST sem corpo.
  @override
  Future<PreviewTokenEntity> createToken() async =>
      PreviewTokenModel.fromJson(
        await api.post('/admin/preview-token', const {}),
      ) ??
      (throw const ApiException('Resposta inesperada do servidor'));
}
