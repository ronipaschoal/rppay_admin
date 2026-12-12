import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay_admin/core/network/api_client.dart';

void main() {
  group('ApiClient', () {
    test('envia o token e o corpo JSON', () async {
      late http.Request sent;
      final api = ApiClient(
        client: MockClient((request) async {
          sent = request;
          return http.Response('{"ok": true}', 200);
        }),
        baseUrl: 'https://api.test',
      )..token = 'abc';

      final body = await api.put('/admin/menus/1', {'label': 'Início'});

      expect(sent.method, 'PUT');
      expect(sent.url.toString(), 'https://api.test/admin/menus/1');
      expect(sent.headers['Authorization'], 'Bearer abc');
      expect(jsonDecode(sent.body), {'label': 'Início'});
      expect(body, {'ok': true});
    });

    test('204 devolve null', () async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('', 204)),
      );
      expect(await api.delete('/x'), isNull);
    });

    test('422 traz a mensagem e os erros por campo', () async {
      final api = ApiClient(
        client: MockClient(
          (_) async => http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'error': 'Dados inválidos',
                'fields': {'url': 'Informe uma url'},
              }),
            ),
            422,
          ),
        ),
      );

      await expectLater(
        api.post('/x', {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', 'Dados inválidos')
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fields, 'fields', {'url': 'Informe uma url'}),
        ),
      );
    });

    test('401 com token avisa onUnauthorized', () async {
      var notified = 0;
      final api =
          ApiClient(
              client: MockClient(
                (_) async => http.Response('{"error": "Sessão expirada"}', 401),
              ),
            )
            ..token = 'velho'
            ..onUnauthorized = () => notified++;

      await expectLater(api.get('/admin/menus'), throwsA(isA<ApiException>()));
      expect(notified, 1);
    });

    test('401 sem token (login errado) não avisa onUnauthorized', () async {
      var notified = 0;
      final api = ApiClient(
        client: MockClient(
          (_) async => http.Response('{"error": "Inválido"}', 401),
        ),
      )..onUnauthorized = () => notified++;

      await expectLater(api.post('/admin/login', {}), throwsA(anything));
      expect(notified, 0);
    });

    test('falha de rede vira ApiException', () async {
      final api = ApiClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        api.get('/x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Sem conexão com o servidor',
          ),
        ),
      );
    });
  });
}
