import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:rppay_admin/features/auth/domain/entities/session_entity.dart';
import 'package:rppay_admin/features/auth/domain/repositories/auth_repository.dart';
import 'package:rppay_admin/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay_admin/features/auth/presentation/cubits/auth_state.dart';

final _session = SessionEntity(token: 't', expiresAt: DateTime.utc(2099));

class _FakeAuthRepository implements AuthRepository {
  SessionEntity? stored;
  Object? loginError;
  int clears = 0;
  int logouts = 0;

  @override
  Future<SessionEntity> login(String username, String password) async {
    if (loginError != null) throw loginError!;
    return stored = _session;
  }

  @override
  Future<SessionEntity?> restore() async => stored;

  @override
  Future<void> logout() async {
    logouts++;
    stored = null;
  }

  @override
  Future<void> clear() async {
    clears++;
    stored = null;
  }
}

void main() {
  late _FakeAuthRepository repository;

  setUp(() => repository = _FakeAuthRepository());

  group('AuthCubit', () {
    blocTest<AuthCubit, AuthState>(
      'restore sem sessão vai para o login',
      build: () => AuthCubit(repository: repository),
      act: (cubit) => cubit.restore(),
      expect: () => [const AuthLoggedOutState()],
    );

    blocTest<AuthCubit, AuthState>(
      'restore com sessão guardada entra direto',
      build: () => AuthCubit(repository: repository..stored = _session),
      act: (cubit) => cubit.restore(),
      expect: () => [const AuthSuccessState()],
    );

    blocTest<AuthCubit, AuthState>(
      'login com campos vazios nem chama a API',
      build: () => AuthCubit(repository: repository),
      act: (cubit) => cubit.login('  ', ''),
      expect: () => [const AuthErrorState('Informe usuário e senha')],
    );

    blocTest<AuthCubit, AuthState>(
      'login correto',
      build: () => AuthCubit(repository: repository),
      act: (cubit) => cubit.login('roni', 'senha-bem-longa'),
      expect: () => [const AuthLoadingState(), const AuthSuccessState()],
    );

    blocTest<AuthCubit, AuthState>(
      'login recusado mostra a mensagem da API',
      build: () => AuthCubit(
        repository: repository
          ..loginError = const ApiException('Usuário ou senha inválidos'),
      ),
      act: (cubit) => cubit.login('roni', 'errada'),
      expect: () => [
        const AuthLoadingState(),
        const AuthErrorState('Usuário ou senha inválidos'),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'logout encerra a sessão',
      build: () => AuthCubit(repository: repository),
      seed: () => const AuthSuccessState(),
      act: (cubit) => cubit.logout(),
      expect: () => [const AuthLoggedOutState()],
      verify: (_) => expect(repository.logouts, 1),
    );

    blocTest<AuthCubit, AuthState>(
      'sessão expirada volta ao login com aviso',
      build: () => AuthCubit(repository: repository),
      seed: () => const AuthSuccessState(),
      act: (cubit) => cubit.sessionExpired(),
      expect: () => [
        const AuthLoggedOutState(message: 'Sessão expirada. Entre novamente.'),
      ],
      verify: (_) => expect(repository.clears, 1),
    );

    blocTest<AuthCubit, AuthState>(
      'sessão expirada fora do admin não faz nada',
      build: () => AuthCubit(repository: repository),
      seed: () => const AuthLoggedOutState(),
      act: (cubit) => cubit.sessionExpired(),
      expect: () => const <AuthState>[],
    );
  });
}
