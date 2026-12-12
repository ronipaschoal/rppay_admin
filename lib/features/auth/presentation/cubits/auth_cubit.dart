import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository repository;

  AuthCubit({required this.repository}) : super(const AuthInitialState());

  Future<void> restore() async {
    final session = await repository.restore();
    emit(
      session == null ? const AuthLoggedOutState() : const AuthSuccessState(),
    );
  }

  Future<void> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      emit(const AuthErrorState('Informe usuário e senha'));
      return;
    }
    emit(const AuthLoadingState());
    try {
      await repository.login(username.trim(), password);
      emit(const AuthSuccessState());
    } catch (e) {
      emit(AuthErrorState('$e'));
    }
  }

  Future<void> logout() async {
    await repository.logout();
    emit(const AuthLoggedOutState());
  }

  /// A API recusou o token (expirou ou foi encerrado em outro lugar).
  Future<void> sessionExpired() async {
    if (state is! AuthSuccessState) return;
    await repository.clear();
    emit(
      const AuthLoggedOutState(message: 'Sessão expirada. Entre novamente.'),
    );
  }
}
