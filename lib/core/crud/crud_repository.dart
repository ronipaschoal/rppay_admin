/// Item editável pelo admin: tem id (null antes de salvo) e pode ser
/// ativado/desativado sem ser excluído.
abstract class CrudEntity {
  int? get id;
  bool get active;

  const CrudEntity();
}

/// Contrato comum dos recursos do admin (menus e itens do drawer).
abstract class CrudRepository<T extends CrudEntity> {
  /// Todos os itens, ativos ou não, na ordem.
  Future<List<T>> list();

  /// Cria [item] (com id null) no fim da lista e devolve o item salvo.
  Future<T> create(T item);

  /// Grava [item] (com id) e devolve o item salvo.
  Future<T> update(T item);

  Future<void> delete(int id);

  /// Grava a nova ordem; [ids] deve ter todos os ids. Devolve a lista.
  Future<List<T>> reorder(List<int> ids);
}
