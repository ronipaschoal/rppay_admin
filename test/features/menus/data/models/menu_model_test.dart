import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/crud/crud_repository.dart';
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

    test('fromJson lê o rascunho: status, posição e a versão publicada', () {
      final menu = MenuModel.fromJson({
        'id': 1,
        'type': 'page',
        'label': 'Início',
        'icon': 'home',
        'route': 'home',
        'position': 0,
        'active': true,
        'status': 'modified',
        'published': {
          'type': 'page',
          'label': 'Home',
          'icon': 'home',
          'route': 'home',
          'position': 2,
          'active': true,
        },
        'draft': {
          'type': 'page',
          'label': 'Início',
          'icon': 'home',
          'route': 'home',
          'position': 0,
          'active': true,
        },
      });

      expect(menu?.status, DraftStatus.modified);
      expect(menu?.hasDraft, isTrue);
      expect(menu?.label, 'Início');
      expect(menu?.position, 0);
      expect(menu?.published?.id, 1);
      expect(menu?.published?.label, 'Home');
      expect(menu?.published?.position, 2);
      expect(menu?.published?.status, DraftStatus.published);
    });

    test('fromJson: item novo sem publicado; sem status é publicado', () {
      final created = MenuModel.fromJson({
        'id': 5,
        'type': 'drawer',
        'label': 'Menu',
        'icon': 'menu',
        'active': true,
        'status': 'new',
        'published': null,
      });
      expect(created?.status, DraftStatus.created);
      expect(created?.published, isNull);

      final old = MenuModel.fromJson({
        'id': 5,
        'type': 'drawer',
        'label': 'Menu',
        'icon': 'menu',
        'active': true,
      });
      expect(old?.status, DraftStatus.published);
      expect(old?.hasDraft, isFalse);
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
