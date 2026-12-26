import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay_admin/app/app.dart';
import 'package:rppay_admin/core/constants/web_view_hosts.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:rppay_admin/features/drawer_items/domain/entities/drawer_item_entity.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_state.dart';
import 'package:rppay_admin/features/simulator/presentation/views/simulator_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Requisições de escrita (POST/PUT) que chegaram à API falsa.
final _writes = <String>[];

/// Responde como a `rppay_api` com um menu e um item de drawer.
final _api = MockClient((request) async {
  if (request.method == 'POST' && request.url.path != '/admin/login') {
    _writes.add('${request.method} ${request.url.path}');
  }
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
    ('POST', '/admin/preview-token') => _json({
      'token': 'ptok',
      'expiresAt': '2099-01-01T00:00:00Z',
    }, 201),
    ('POST', '/admin/menus') => _json({
      'error': 'Dados inválidos',
      'fields': {'url': 'Mensagem de erro da API'},
    }, 422),
    _ => _json({'error': 'Rota não encontrada'}, 404),
  };
});

void main() {
  testWidgets('login, listas e validação da url de webview nos formulários', (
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

    // Url de webview: domínios liberados como ajuda do campo.
    _writes.clear();
    await tester.tap(find.text('Novo menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Página do app').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Página web').last);
    await tester.pumpAndSettle();
    expect(find.text(WebViewHosts.helperText), findsOneWidget);
    final urlField = find.widgetWithText(TextField, 'Url');

    // Domínio fora da lista: erro no campo, sem chamar a API.
    await tester.enterText(urlField, 'https://example.com/ajuda');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text(WebViewHosts.invalidMessage), findsOneWidget);
    expect(_writes, isEmpty);

    // Url liberada vai para a API, e o erro 422 dela aparece no campo.
    await tester.enterText(
      urlField,
      'https://webview.ronipaschoal.com.br/ajuda?u={user.name}',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(_writes, ['POST /admin/menus']);
    expect(find.text('Mensagem de erro da API'), findsOneWidget);
    expect(find.text(WebViewHosts.invalidMessage), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);

    // Aba do menu lateral.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu lateral'));
    await tester.pumpAndSettle();
    expect(find.text('— Divisor —'), findsOneWidget);

    // Item que abre webview com http (sem s): erro no campo, sem chamar a API.
    _writes.clear();
    await tester.tap(find.text('Novo item'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<DrawerItemAction>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir página web no app').last);
    await tester.pumpAndSettle();
    expect(find.text(WebViewHosts.helperText), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Url'),
      'http://webview.ronipaschoal.com.br/ajuda',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text(WebViewHosts.invalidMessage), findsOneWidget);
    expect(_writes, isEmpty);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    // Simulador: na tela estreita do teste, abre pelo botão.
    await tester.tap(find.byTooltip('Simular'));
    await tester.pumpAndSettle();
    expect(find.text('Simulador'), findsOneWidget);
    // Começa no rascunho, com o token de pré-visualização na url.
    expect(
      find.text('https://rppay.ronipaschoal.com.br?preview=ptok'),
      findsOneWidget,
    );
    await tester.tap(find.text('Publicado'));
    await tester.pumpAndSettle();
    expect(find.text('https://rppay.ronipaschoal.com.br'), findsOneWidget);
    expect(find.text('Publicado: o que o app mostra hoje.'), findsOneWidget);
    await tester.tap(find.text('Rascunho'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://rppay.ronipaschoal.com.br?preview=ptok'),
      findsOneWidget,
    );

    // Produção | Dev: o app de dev abre no publicado, com o rascunho
    // desabilitado (o token é da API deste admin).
    Finder envSegment(String label) => find.descendant(
      of: find.byKey(SimulatorView.envToggleKey),
      matching: find.text(label),
    );
    Finder modeSegment(String label) => find.descendant(
      of: find.byKey(SimulatorView.modeToggleKey),
      matching: find.text(label),
    );
    await tester.tap(envSegment('Dev'));
    await tester.pumpAndSettle();
    expect(find.text('https://dev.rppay.ronipaschoal.com.br'), findsOneWidget);
    expect(find.text('dev.rppay.ronipaschoal.com.br'), findsOneWidget);
    expect(
      find.text(
        'Publicado: o que o app mostra hoje. '
        '${SimulatorView.draftUnavailableMessage}.',
      ),
      findsOneWidget,
    );
    final modes = tester.widget<SegmentedButton<SimulatorMode>>(
      find.byKey(SimulatorView.modeToggleKey),
    );
    expect(modes.segments.first.enabled, isFalse);
    expect(
      find.byTooltip(SimulatorView.draftUnavailableMessage),
      findsOneWidget,
    );
    await tester.tap(modeSegment('Rascunho'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('https://dev.rppay.ronipaschoal.com.br'), findsOneWidget);
    await tester.tap(envSegment('Produção'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://rppay.ronipaschoal.com.br?preview=ptok'),
      findsOneWidget,
    );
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
