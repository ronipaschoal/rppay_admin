/// Hosts que a webview do app RP Pay abre.
///
/// Manter igual a `WebViewConstants.allowedHosts` do app
/// (`rppay/lib/core/constants/web_view_constants.dart`) e a
/// `WebViewHosts::ALLOWED` da API (`rppay_api/api/src/Resource.php`), que
/// recusa com 422 o que estiver fora da lista. Mesma regra do app: host
/// exato, ou `*.` para qualquer subdomínio (sem o domínio puro).
class WebViewHosts {
  static const allowed = <String>['webview.ronipaschoal.com.br'];

  /// Mesma mensagem que a API devolve no campo.
  static final invalidMessage =
      'A webview do app só abre urls https destes domínios: '
      '${allowed.join(', ')}';

  /// Texto de ajuda dos campos de url de webview.
  static final helperText =
      'Domínios liberados no app: ${allowed.join(', ')}. Aceita '
      '{user.name}, {user.firstName}, {user.agency} e {user.account}.';

  static bool allows(String host) {
    host = host.toLowerCase();
    return allowed.any((pattern) {
      pattern = pattern.toLowerCase();
      return pattern.startsWith('*.')
          ? host.endsWith(pattern.substring(1))
          : host == pattern;
    });
  }

  /// [invalidMessage] se [url] não for https de um host de [allowed]; null
  /// se for. Os marcadores `{user.campo}` valem no caminho e na query, não
  /// no host.
  static String? validate(String url) {
    url = url.trim();
    final authority = RegExp(r'^[^:/?#]+://([^/?#]*)').firstMatch(url)?[1];
    final uri = Uri.tryParse(url.replaceAll(_placeholder, 'x'));
    final valid =
        authority != null &&
        !authority.contains('{') &&
        uri != null &&
        uri.scheme == 'https' &&
        allows(uri.host);
    return valid ? null : invalidMessage;
  }

  static final _placeholder = RegExp(r'\{[\w.]+\}');
}
