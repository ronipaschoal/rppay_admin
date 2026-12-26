import '../../../../core/crud/crud_repository.dart';

enum DrawerItemKind {
  /// Linha clicável, com [DrawerItemEntity.action].
  item,

  /// Título de um grupo de itens.
  section,

  /// Linha divisória.
  divider,
}

enum DrawerItemAction {
  /// Troca para a aba da página nativa de rota [DrawerItemEntity.actionValue].
  tab('tab'),

  /// Abre a url [DrawerItemEntity.actionValue] numa webview do app.
  webview('webview'),

  /// Abre a url [DrawerItemEntity.actionValue] fora do app.
  externalLink('external_link'),

  /// Mostra a mensagem [DrawerItemEntity.actionValue].
  snackbar('snackbar'),

  /// Sai da conta.
  logout('logout');

  /// Nome na API.
  final String apiName;

  const DrawerItemAction(this.apiName);
}

/// Item do menu lateral do app.
class DrawerItemEntity extends CrudEntity {
  @override
  final int? id;
  final DrawerItemKind kind;

  /// Preenchido em `item` e `section`.
  final String? label;

  /// Preenchido em `item`.
  final String? icon;

  /// Cor do ícone e do texto em `#RRGGBB`; `null` usa a cor padrão.
  final String? color;

  /// Preenchido em `item`.
  final DrawerItemAction? action;

  /// Rota, url ou mensagem, conforme [action]; `null` em `logout`.
  final String? actionValue;
  @override
  final bool active;
  @override
  final int position;
  @override
  final DraftStatus status;
  @override
  final DrawerItemEntity? published;

  const DrawerItemEntity({
    this.id,
    required this.kind,
    this.label,
    this.icon,
    this.color,
    this.action,
    this.actionValue,
    this.active = true,
    this.position = 0,
    this.status = DraftStatus.published,
    this.published,
  });

  DrawerItemEntity copyWith({bool? active}) => DrawerItemEntity(
    id: id,
    kind: kind,
    label: label,
    icon: icon,
    color: color,
    action: action,
    actionValue: actionValue,
    active: active ?? this.active,
    position: position,
    status: status,
    published: published,
  );
}
