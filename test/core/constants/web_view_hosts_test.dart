import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/constants/web_view_hosts.dart';

void main() {
  group('WebViewHosts.validate', () {
    test('aceita https de um domínio liberado, com marcadores', () {
      expect(
        WebViewHosts.validate(
          'https://webview.ronipaschoal.com.br/rppay/card?name={user.firstName}',
        ),
        isNull,
      );
    });

    test('host sem diferenciar maiúsculas', () {
      expect(
        WebViewHosts.validate('https://WebView.RoniPaschoal.com.br/x'),
        isNull,
      );
    });

    for (final url in [
      '',
      'webview.ronipaschoal.com.br/x',
      'http://webview.ronipaschoal.com.br/x',
      'javascript:alert(1)',
      'https://example.com/x',
      'https://ronipaschoal.com.br/x',
      'https://webview.ronipaschoal.com.br.evil.com/x',
      'https://{user.firstName}.ronipaschoal.com.br/x',
    ]) {
      test('recusa "$url"', () {
        expect(WebViewHosts.validate(url), WebViewHosts.invalidMessage);
      });
    }

    test('a mensagem e a ajuda listam os domínios liberados', () {
      for (final host in WebViewHosts.allowed) {
        expect(WebViewHosts.invalidMessage, contains(host));
        expect(WebViewHosts.helperText, contains(host));
      }
    });
  });

  group('WebViewHosts.allows', () {
    test('host exato', () {
      expect(WebViewHosts.allows('webview.ronipaschoal.com.br'), isTrue);
      expect(WebViewHosts.allows('outro.ronipaschoal.com.br'), isFalse);
      expect(WebViewHosts.allows(''), isFalse);
    });
  });
}
