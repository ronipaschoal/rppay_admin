import '../../../../core/crud/crud_repository.dart';
import '../../domain/entities/drawer_item_entity.dart';

class DrawerItemModel extends DrawerItemEntity {
  const DrawerItemModel({
    super.id,
    required super.kind,
    super.label,
    super.icon,
    super.color,
    super.action,
    super.actionValue,
    super.active,
    super.position,
    super.status,
    super.published,
  });

  static final _actions = {
    for (final action in DrawerItemAction.values) action.apiName: action,
  };

  /// `null` se o item não tiver o formato esperado.
  static DrawerItemModel? fromJson(Object? json) {
    if (json case {
      'id': final int id,
      'kind': final String kind,
      'active': final bool active,
    }) {
      final itemKind = DrawerItemKind.values.asNameMap()[kind];
      if (itemKind == null) return null;
      return DrawerItemModel(
        id: id,
        kind: itemKind,
        label: json['label'] as String?,
        icon: json['icon'] as String?,
        color: json['color'] as String?,
        action: _actions[json['action']],
        actionValue: json['actionValue'] as String?,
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

  /// Corpo de criação/edição. Envia só os campos que o [DrawerItemKind] usa.
  static Map<String, dynamic> toJson(DrawerItemEntity item) => {
    'kind': item.kind.name,
    if (item.kind != DrawerItemKind.divider) ...{
      'label': item.label,
      'color': item.color,
    },
    if (item.kind == DrawerItemKind.item) ...{
      'icon': item.icon,
      'action': item.action?.apiName,
      if (item.action != DrawerItemAction.logout)
        'actionValue': item.actionValue,
    },
    'active': item.active,
  };
}
