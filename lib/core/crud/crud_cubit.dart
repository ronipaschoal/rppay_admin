import 'package:flutter_bloc/flutter_bloc.dart';
import '../network/api_client.dart';
import 'crud_repository.dart';
import 'crud_state.dart';

/// Lista, cria, edita, exclui, ativa/desativa e reordena itens de um
/// [CrudRepository].
class CrudCubit<T extends CrudEntity> extends Cubit<CrudState<T>> {
  final CrudRepository<T> repository;

  /// Troca o `active` de um item (cada entidade sabe se copiar).
  final T Function(T item, bool active) withActive;

  /// Chamado depois que a API confirma uma mudança (criar, editar,
  /// ativar/desativar, excluir ou reordenar). O simulador usa para recarregar.
  final void Function()? onChanged;

  CrudCubit({
    required this.repository,
    required this.withActive,
    this.onChanged,
  }) : super(CrudInitialState<T>());

  int _errorId = 0;

  List<T> get _items => switch (state) {
    CrudSuccessState<T>(:final items) => items,
    _ => const [],
  };

  Future<void> load() async {
    emit(CrudLoadingState<T>());
    try {
      emit(CrudSuccessState<T>(await repository.list()));
    } catch (e) {
      emit(CrudErrorState<T>('Erro ao carregar: $e'));
    }
  }

  /// Cria ou edita [item]. Devolve `null` se salvou, ou o erro (com os erros
  /// por campo, para o formulário mostrar).
  Future<ApiException?> save(T item) async {
    try {
      final saved = item.id == null
          ? await repository.create(item)
          : await repository.update(item);
      final items = _items;
      final index = items.indexWhere((i) => i.id == saved.id);
      emit(
        CrudSuccessState<T>(
          index == -1
              ? [...items, saved]
              : [...items.take(index), saved, ...items.skip(index + 1)],
        ),
      );
      onChanged?.call();
      return null;
    } on ApiException catch (e) {
      return e;
    } catch (e) {
      return ApiException('$e');
    }
  }

  Future<void> setActive(T item, bool active) => _run(
    () async => _replace(await repository.update(withActive(item, active))),
  );

  Future<void> delete(T item) => _run(() async {
    await repository.delete(item.id!);
    emit(CrudSuccessState<T>(_items.where((i) => i.id != item.id).toList()));
  });

  /// Move o item de [oldIndex] para [newIndex] (índices já ajustados, como
  /// em `ReorderableListView.onReorderItem`). Mostra a nova ordem na hora e
  /// volta à anterior se a API falhar.
  Future<void> move(int oldIndex, int newIndex) async {
    final previous = _items;
    final items = [...previous];
    items.insert(newIndex, items.removeAt(oldIndex));
    emit(CrudSuccessState<T>(items));
    try {
      emit(
        CrudSuccessState<T>(
          await repository.reorder([for (final i in items) i.id!]),
        ),
      );
      onChanged?.call();
    } catch (e) {
      _emitError(previous, 'Não foi possível reordenar: $e');
    }
  }

  void _replace(T saved) {
    emit(
      CrudSuccessState<T>([
        for (final item in _items) item.id == saved.id ? saved : item,
      ]),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      onChanged?.call();
    } catch (e) {
      _emitError(_items, '$e');
    }
  }

  void _emitError(List<T> items, String error) {
    emit(CrudSuccessState<T>(items, error: error, errorId: ++_errorId));
  }
}
