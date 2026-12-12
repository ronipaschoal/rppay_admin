import '../../../../core/crud/crud_repository.dart';

enum MenuType {
  /// Página nativa do app, identificada por [MenuEntity.route].
  page,

  /// Página web carregada de [MenuEntity.url].
  webview,

  /// Abre o menu lateral em vez de trocar de aba.
  drawer,
}

/// Item da barra inferior do app.
class MenuEntity extends CrudEntity {
  @override
  final int? id;
  final MenuType type;
  final String label;
  final String icon;

  /// Preenchido quando [type] é [MenuType.page].
  final String? route;

  /// Preenchido quando [type] é [MenuType.webview].
  final String? url;
  @override
  final bool active;

  const MenuEntity({
    this.id,
    required this.type,
    required this.label,
    required this.icon,
    this.route,
    this.url,
    this.active = true,
  });

  MenuEntity copyWith({bool? active}) => MenuEntity(
    id: id,
    type: type,
    label: label,
    icon: icon,
    route: route,
    url: url,
    active: active ?? this.active,
  );
}
