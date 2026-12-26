/// Token de pré-visualização: deixa o app (no simulador) ler a versão em
/// rascunho dos menus. Só leitura, válido até [expiresAt].
class PreviewTokenEntity {
  final String token;
  final DateTime expiresAt;

  const PreviewTokenEntity({required this.token, required this.expiresAt});
}
