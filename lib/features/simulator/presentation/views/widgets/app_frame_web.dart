import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// O app publicado num iframe. Um [key] novo recria o iframe, o que
/// recarrega o app.
class AppFrame extends StatelessWidget {
  final String url;

  const AppFrame({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final iframe = element as web.HTMLIFrameElement;
        iframe.src = url;
        iframe.title = 'Simulador do RP Pay';
        iframe.style
          ..border = 'none'
          ..width = '100%'
          ..height = '100%';
      },
    );
  }
}
