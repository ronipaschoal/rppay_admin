import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/features/drawer_items/data/models/drawer_item_model.dart';
import 'package:rppay_admin/features/drawer_items/domain/entities/drawer_item_entity.dart';

void main() {
  group('DrawerItemModel', () {
    test('fromJson lê a ação com o nome da API', () {
      final item = DrawerItemModel.fromJson({
        'id': 7,
        'kind': 'item',
        'label': 'Site',
        'icon': 'public',
        'color': '#1E88E5',
        'action': 'external_link',
        'actionValue': 'https://x.com',
        'position': 0,
        'active': true,
      });

      expect(item?.action, DrawerItemAction.externalLink);
      expect(item?.color, '#1E88E5');
    });

    test('toJson de um divisor envia só kind e active', () {
      const item = DrawerItemEntity(
        kind: DrawerItemKind.divider,
        label: 'sobrou',
        action: DrawerItemAction.tab,
      );

      expect(DrawerItemModel.toJson(item), {'kind': 'divider', 'active': true});
    });

    test('toJson de um item de logout não envia actionValue', () {
      const item = DrawerItemEntity(
        kind: DrawerItemKind.item,
        label: 'Sair',
        icon: 'logout',
        color: '#D32F2F',
        action: DrawerItemAction.logout,
        actionValue: 'sobrou',
      );

      expect(DrawerItemModel.toJson(item), {
        'kind': 'item',
        'label': 'Sair',
        'color': '#D32F2F',
        'icon': 'logout',
        'action': 'logout',
        'active': true,
      });
    });
  });
}
