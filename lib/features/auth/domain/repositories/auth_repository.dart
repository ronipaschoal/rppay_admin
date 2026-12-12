import '../entities/session_entity.dart';

abstract class AuthRepository {
  /// Entra e guarda a sessão; lança erro com usuário/senha inválidos.
  Future<SessionEntity> login(String username, String password);

  /// Sessão guardada de um login anterior, se ainda válida.
  Future<SessionEntity?> restore();

  /// Encerra a sessão na API (se possível) e a apaga localmente.
  Future<void> logout();

  /// Apaga a sessão local sem chamar a API (ex.: ela já expirou).
  Future<void> clear();
}
