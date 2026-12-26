/// Ambiente de um app do RP Pay.
enum AppEnvironment {
  production('Produção'),
  development('Dev');

  final String label;

  const AppEnvironment(this.label);
}

/// Os apps que o simulador mostra: o deste ambiente ([home]) e o do outro.
///
/// O rascunho só existe no app de [home]: o token de pré-visualização é
/// gerado pela API deste admin, que é a mesma do app deste ambiente.
class SimulatorApps {
  static const productionDefault = 'https://rppay.ronipaschoal.com.br';
  static const developmentDefault = 'https://dev.rppay.ronipaschoal.com.br';

  final AppEnvironment home;
  final String productionUrl;
  final String developmentUrl;

  const SimulatorApps({
    required this.home,
    this.productionUrl = productionDefault,
    this.developmentUrl = developmentDefault,
  });

  /// Monta a partir dos `--dart-define` (vazios = não definidos):
  ///
  /// * [appEnv] (`APP_ENV`): `production` ou `development`, o ambiente deste
  ///   admin. Sem ele, é `development` se [appUrl] for o app de dev, e
  ///   `production` nos outros casos.
  /// * [appUrl] (`APP_URL`): o app deste ambiente; vale no lugar de
  ///   [prodUrl] ou [devUrl] (para apontar para um app local, por exemplo).
  /// * [prodUrl] / [devUrl] (`APP_URL_PROD` / `APP_URL_DEV`): os apps de
  ///   cada ambiente.
  factory SimulatorApps.resolve({
    String appEnv = '',
    String appUrl = '',
    String prodUrl = '',
    String devUrl = '',
  }) {
    final prod = prodUrl.isEmpty ? productionDefault : prodUrl;
    final dev = devUrl.isEmpty ? developmentDefault : devUrl;
    final home = switch (appEnv) {
      'development' => AppEnvironment.development,
      'production' => AppEnvironment.production,
      _ when appUrl.isNotEmpty && appUrl == dev => AppEnvironment.development,
      _ => AppEnvironment.production,
    };
    final own = appUrl.isEmpty ? null : appUrl;
    return SimulatorApps(
      home: home,
      productionUrl: home == AppEnvironment.production ? own ?? prod : prod,
      developmentUrl: home == AppEnvironment.development ? own ?? dev : dev,
    );
  }

  /// Valores do build (`--dart-define`).
  factory SimulatorApps.fromEnvironment() => SimulatorApps.resolve(
    appEnv: const String.fromEnvironment('APP_ENV'),
    appUrl: const String.fromEnvironment('APP_URL'),
    prodUrl: const String.fromEnvironment('APP_URL_PROD'),
    devUrl: const String.fromEnvironment('APP_URL_DEV'),
  );

  String urlOf(AppEnvironment env) => switch (env) {
    AppEnvironment.production => productionUrl,
    AppEnvironment.development => developmentUrl,
  };

  /// Se o rascunho pode ser mostrado no app de [env].
  bool draftAvailable(AppEnvironment env) => env == home;
}
