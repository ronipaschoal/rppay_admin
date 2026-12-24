import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay_admin/app/app.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Responde como a `rppay_api` com um menu e um item de drawer.
final _api = MockClient((request) async {
  return switch ((request.method, request.url.path)) {
    ('POST', '/admin/login') => _json({
      'token': 'tok',
      'expiresAt': '2099-01-01T00:00:00Z',
    }),
    ('GET', '/admin/menus') => _json([
      {
        'id': 1,
        'type': 'page',
        'label': 'Home',
        'icon': 'home',
        'route': 'home',
        'position': 0,
        'active': true,
      },
    ]),
    ('GET', '/admin/drawer-items') => _json([
      {'id': 1, 'kind': 'divider', 'position': 0, 'active': true},
    ]),
    ('POST', '/admin/menus') => _json({
      'error': 'Dados inválidos',
      'fields': {'url': 'Informe uma url http(s) válida'},
    }, 422),
    _ => _json({'error': 'Rota não encontrada'}, 404),
  };
});

void main() {
  testWidgets('login, lista de menus e erro de validação no formulário', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(App(api: ApiClient(client: _api)));
    await tester.pumpAndSettle();

    // Sem sessão guardada: tela de login.
    expect(find.text('Entrar'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'roni');
    await tester.enterText(find.byType(TextField).at(1), 'senha-bem-longa');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    // Lista de menus da API.
    expect(find.text('Barra inferior'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Página do app: Início'), findsOneWidget);

    // Erro por campo da API aparece no campo do formulário.
    await tester.tap(find.text('Novo menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Página do app').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Página web').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe uma url http(s) válida'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);

    // Aba do menu lateral.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu lateral'));
    await tester.pumpAndSettle();
    expect(find.text('— Divisor —'), findsOneWidget);

    // Simulador: na tela estreita do teste, abre pelo botão.
    await tester.tap(find.byTooltip('Simular'));
    await tester.pumpAndSettle();
    expect(find.text('Simulador'), findsOneWidget);
    expect(find.text('https://rppay.ronipaschoal.com.br'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Simulador'), findsNothing);
  });

  testWidgets('em tela larga o simulador fica ao lado das listas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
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

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Simulador'), findsOneWidget);
    expect(find.byTooltip('Simular'), findsNothing);
  });
}
