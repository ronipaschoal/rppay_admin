import 'dart:convert';

import 'package:http/http.dart' as http;

/// Falha ao falar com a API. [fields] traz os erros de validação por campo
/// (status 422), com os nomes de campo do JSON.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, String> fields;

  const ApiException(this.message, {this.statusCode, this.fields = const {}});

  @override
  String toString() => message;
}

/// Cliente da `rppay_api`. Envia [token] como `Authorization: Bearer` e
/// chama [onUnauthorized] quando a API responde 401 com um token (sessão
/// expirada ou encerrada).
class ApiClient {
  /// Para apontar para outra API (ex.: local), rode com
  /// `--dart-define=API_BASE_URL=http://127.0.0.1:8000`.
  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.rppay.ronipaschoal.com.br',
  );

  static const _timeout = Duration(seconds: 15);

  final http.Client? _client;
  final String baseUrl;
  String? token;
  void Function()? onUnauthorized;

  ApiClient({this._client, this.baseUrl = defaultBaseUrl});

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body);

  Future<dynamic> put(String path, Object body) => _send('PUT', path, body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Corpo JSON decodificado da resposta, ou `null` em 204.
  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final client = _client ?? http.Client();
    final sentToken = token;
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Accept'] = 'application/json';
      if (sentToken != null) {
        request.headers['Authorization'] = 'Bearer $sentToken';
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await http.Response.fromStream(
        await client.send(request).timeout(_timeout),
      );
    } catch (_) {
      throw const ApiException('Sem conexão com o servidor');
    } finally {
      if (_client == null) client.close();
    }

    final decoded = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (response.statusCode == 401 && sentToken != null) {
      onUnauthorized?.call();
    }
    final error = decoded is Map ? decoded : const {};
    throw ApiException(
      error['error'] is String
          ? error['error'] as String
          : 'Erro ${response.statusCode}',
      statusCode: response.statusCode,
      fields: {
        if (error['fields'] case final Map fields)
          for (final MapEntry(:key, :value) in fields.entries) '$key': '$value',
      },
    );
  }

  static dynamic _decode(http.Response response) {
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }
}
