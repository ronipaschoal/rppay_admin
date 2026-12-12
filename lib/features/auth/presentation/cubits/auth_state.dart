import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Verificando se há uma sessão guardada.
class AuthInitialState extends AuthState {
  const AuthInitialState();
}

/// Sem sessão: mostra o login. [message] explica por quê, se houver motivo
/// (ex.: sessão expirada).
class AuthLoggedOutState extends AuthState {
  final String? message;

  const AuthLoggedOutState({this.message});

  @override
  List<Object?> get props => [message];
}

class AuthLoadingState extends AuthState {
  const AuthLoadingState();
}

class AuthSuccessState extends AuthState {
  const AuthSuccessState();
}

/// Login recusado; continua na tela de login.
class AuthErrorState extends AuthState {
  final String message;

  const AuthErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
