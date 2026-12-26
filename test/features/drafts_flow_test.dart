import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay_admin/app/app.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object? body, [int status = 200]) => body == null
    ? http.Response('', 204)
    : http.Response.bytes(utf8.encode(jsonEncode(body)), status);

const _home = {
  'type': 'page',
  'label': 'Home',
  'icon': 'home',
  'route': 'home',
  'position': 0,
  'active': true,
};

const _logout = {
  'kind': 'item',
  'label': 'Sair da conta',
  'icon': 'logout',
  'action': 'logout',
  'position': 0,
  'active': true,
};

/// Ações de rascunho (publish/discard) que chegaram à API falsa.
final _actions = <String>[];

final _api = MockClient((request) async {
  final route = (request.method, request.url.path);
  if (request.url.path.endsWith('/publish') ||
      request.url.path.endsWith('/discard')) {
    _actions.add('${request.method} ${request.url.path}');
    // ModSecurity recusa POST sem corpo: o admin sempre manda `{}`.
    expect(request.body, '{}');
  }
  return switch (route) {
    ('POST', '/admin/preview-token') => _json({
      'token': 'ptok',
      'expiresAt': '2099-01-01T00:00:00Z',
    }, 201),
    ('GET', '/admin/menus') => _json([
      {
        'id': 1,
        ..._home,
        'label': 'Início',
        'status': 'modified',
        'published': _home,
        'draft': {..._home, 'label': 'Início'},
      },
      {
        'id': 2,
        'type': 'drawer',
        'label': 'Extra',
        'icon': 'menu',
        'position': 1,
        'active': true,
        'status': 'new',
        'published': null,
        'draft': {
          'type': 'drawer',
          'label': 'Extra',
          'icon': 'menu',
          'position': 1,
          'active': true,
        },
      },
    ]),
    ('POST', '/admin/menus/1/publish') => _json({
      'id': 1,
      ..._home,
      'label': 'Início',
      'status': 'published',
      'published': {..._home, 'label': 'Início'},
      'draft': null,
    }),
    ('POST', '/admin/menus/2/discard') => _json(null),
    ('GET', '/admin/drawer-items') => _json([
      {
        'id': 7,
        ..._logout,
        'status': 'deleted',
        'published': _logout,
        'draft': null,
      },
    ]),
    ('POST', '/admin/drawer-items/7/discard') => _json({
      'id': 7,
      ..._logout,
      'status': 'published',
      'published': _logout,
      'draft': null,
    }),
    _ => _json({'error': 'Rota não encontrada'}, 404),
  };
});

void main() {
  testWidgets('publicar, descartar e desfazer exclusão item a item', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'session': jsonEncode({
        'token': 'tok',
        'expiresAt': '2099-01-01T00:00:00Z',
      }),
    });
    await tester.pumpWidget(App(api: ApiClient(client: _api)));
    await tester.pumpAndSettle();

    // Rascunho na lista: valores do rascunho e etiquetas do status.
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Alterado'), findsOneWidget);
    expect(find.text('Novo'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Publicar'), findsNWidgets(2));

    // Publicar abre o diff e só publica ao confirmar.
    await tester.tap(find.widgetWithText(TextButton, 'Publicar').first);
    await tester.pumpAndSettle();
    expect(find.text('Publicar "Início"?'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byKey(const ValueKey('diff-added-Rótulo')), findsOneWidget);
    expect(_actions, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Publicar'));
    await tester.pumpAndSettle();
    expect(_actions, ['POST /admin/menus/1/publish']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Alterado'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Publicar'), findsOneWidget);

    // Descartar um novo pede confirmação e tira o item da lista.
    await tester.tap(find.byTooltip('Descartar rascunho'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ainda não foi publicado'), findsOneWidget);
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(_actions.last, 'POST /admin/menus/2/discard');
    expect(find.text('Extra'), findsNothing);
    expect(find.text('Novo'), findsNothing);

    // Exclusão pendente: riscada, sem chave nem editar, com "Desfazer".
    await tester.tap(find.text('Menu lateral'));
    await tester.pumpAndSettle();
    expect(find.text('Exclusão pendente'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Sair da conta').first);
    expect(title.style?.decoration, TextDecoration.lineThrough);
    expect(find.byType(Switch), findsNothing);
    expect(find.byTooltip('Editar'), findsNothing);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(_actions.last, 'POST /admin/drawer-items/7/discard');
    expect(find.text('Exclusão pendente'), findsNothing);
    expect(find.byType(Switch), findsOneWidget);
  });
}
