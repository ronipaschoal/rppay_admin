import '../../../../core/crud/crud_repository.dart';
import '../../domain/entities/menu_entity.dart';

class MenuModel extends MenuEntity {
  const MenuModel({
    super.id,
    required super.type,
    required super.label,
    required super.icon,
    super.route,
    super.url,
    super.active,
    super.position,
    super.status,
    super.published,
  });

  /// `null` se o item não tiver o formato esperado.
  static MenuModel? fromJson(Object? json) {
    if (json case {
      'id': final int id,
      'type': final String type,
      'label': final String label,
      'icon': final String icon,
      'active': final bool active,
    }) {
      final menuType = MenuType.values.asNameMap()[type];
      if (menuType == null) return null;
      return MenuModel(
        id: id,
        type: menuType,
        label: label,
        icon: icon,
        route: json['route'] as String?,
        url: json['url'] as String?,
        active: active,
        position: json['position'] is int ? json['position'] as int : 0,
        status: DraftStatus.fromApi(json['status']),
        // A versão publicada vem sem id: usa o do item.
        published: switch (json['published']) {
          final Map published => fromJson({...published, 'id': id}),
          _ => null,
        },
      );
    }
    return null;
  }

  /// Corpo de criação/edição. Só o campo do tipo escolhido é enviado.
  static Map<String, dynamic> toJson(MenuEntity menu) => {
    'type': menu.type.name,
    'label': menu.label,
    'icon': menu.icon,
    if (menu.type == MenuType.page) 'route': menu.route,
    if (menu.type == MenuType.webview) 'url': menu.url,
    'active': menu.active,
  };
}
