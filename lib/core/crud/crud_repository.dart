/// Situação do rascunho de um item. O que o admin muda fica em rascunho até
/// o item ser publicado; o app só vê a versão publicada.
enum DraftStatus {
  /// Sem alterações pendentes.
  published('published'),

  /// Criado no admin e ainda não publicado (o app não vê).
  created('new'),

  /// Publicado, com alterações pendentes.
  modified('modified'),

  /// Exclusão pendente (o app ainda vê o item).
  deleted('deleted');

  /// Nome na API.
  final String apiName;

  const DraftStatus(this.apiName);

  /// Valor desconhecido ou ausente (API antiga) conta como publicado.
  static DraftStatus fromApi(Object? value) => values.firstWhere(
    (status) => status.apiName == value,
    orElse: () => published,
  );
}

/// Item editável pelo admin: tem id (null antes de salvo) e pode ser
/// ativado/desativado sem ser excluído. Os campos do item são os do
/// rascunho (o que será publicado); [published] é a versão que o app vê.
abstract class CrudEntity {
  int? get id;
  bool get active;

  /// Posição na lista (0 = primeiro), no rascunho.
  int get position;

  DraftStatus get status;

  /// Versão publicada do item (mesmo tipo dele); `null` se é novo.
  CrudEntity? get published;

  /// Tem algo para publicar ou descartar.
  bool get hasDraft => status != DraftStatus.published;

  const CrudEntity();
}

/// Contrato comum dos recursos do admin (menus e itens do drawer).
abstract class CrudRepository<T extends CrudEntity> {
  /// Todos os itens, ativos ou não, na ordem do rascunho.
  Future<List<T>> list();

  /// Cria [item] (com id null) no fim da lista, como rascunho novo, e
  /// devolve o item salvo.
  Future<T> create(T item);

  /// Grava [item] (com id) no rascunho e devolve o item salvo.
  Future<T> update(T item);

  /// Exclui: um item novo some; um publicado fica com exclusão pendente.
  Future<void> delete(int id);

  /// Grava a nova ordem no rascunho; [ids] deve ter todos os ids. Devolve a
  /// lista.
  Future<List<T>> reorder(List<int> ids);

  /// Publica o rascunho do item. Devolve o item publicado, ou `null` se a
  /// publicação era uma exclusão (o item sumiu).
  Future<T?> publish(int id);

  /// Descarta o rascunho do item. Devolve o item publicado, ou `null` se
  /// ele era novo (o item sumiu).
  Future<T?> discard(int id);
}
