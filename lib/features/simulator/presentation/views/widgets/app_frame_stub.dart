import 'package:flutter/material.dart';

/// Placeholder do iframe fora da web (o admin só roda na web; isto existe
/// para os testes).
class AppFrame extends StatelessWidget {
  final String url;

  const AppFrame({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(child: Text(url, textAlign: TextAlign.center)),
    );
  }
}
