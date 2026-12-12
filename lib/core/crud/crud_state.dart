import 'package:equatable/equatable.dart';
import 'crud_repository.dart';

abstract class CrudState<T extends CrudEntity> extends Equatable {
  const CrudState();

  @override
  List<Object?> get props => [];
}

class CrudInitialState<T extends CrudEntity> extends CrudState<T> {
  const CrudInitialState();
}

class CrudLoadingState<T extends CrudEntity> extends CrudState<T> {
  const CrudLoadingState();
}

class CrudSuccessState<T extends CrudEntity> extends CrudState<T> {
  final List<T> items;

  /// Erro de uma ação (excluir, reordenar...) para mostrar uma vez, sem
  /// tirar a lista da tela. [errorId] muda a cada erro, para dois erros
  /// iguais seguidos ainda gerarem estados diferentes.
  final String? error;
  final int errorId;

  const CrudSuccessState(this.items, {this.error, this.errorId = 0});

  @override
  List<Object?> get props => [items, error, errorId];
}

class CrudErrorState<T extends CrudEntity> extends CrudState<T> {
  final String message;

  const CrudErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
