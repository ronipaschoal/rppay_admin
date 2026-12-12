import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/features/menus/data/models/menu_model.dart';
import 'package:rppay_admin/features/menus/domain/entities/menu_entity.dart';

void main() {
  group('MenuModel', () {
    test('fromJson lê um menu do admin', () {
      final menu = MenuModel.fromJson({
        'id': 3,
        'type': 'webview',
        'label': 'Card',
        'icon': 'credit_card',
        'url': 'https://x.com',
        'position': 2,
        'active': false,
      });

      expect(menu?.id, 3);
      expect(menu?.type, MenuType.webview);
      expect(menu?.url, 'https://x.com');
      expect(menu?.active, isFalse);
    });

    test('fromJson devolve null fora do formato', () {
      expect(MenuModel.fromJson({'id': 1, 'type': 'novo'}), isNull);
      expect(MenuModel.fromJson('texto'), isNull);
    });

    test('toJson envia só o campo do tipo escolhido', () {
      const menu = MenuEntity(
        id: 1,
        type: MenuType.page,
        label: 'Pix',
        icon: 'pix',
        route: 'pix',
        url: 'https://sobrou-de-quando-era-webview.com',
      );

      expect(MenuModel.toJson(menu), {
        'type': 'page',
        'label': 'Pix',
        'icon': 'pix',
        'route': 'pix',
        'active': true,
      });
    });
  });
}
