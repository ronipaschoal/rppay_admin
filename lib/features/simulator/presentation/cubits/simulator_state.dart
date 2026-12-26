import 'package:equatable/equatable.dart';
import '../../domain/entities/simulator_apps.dart';

/// Versão do app mostrada no simulador.
enum SimulatorMode {
  /// Rascunho: o app lê os menus com um token de pré-visualização.
  draft,

  /// O que o app mostra hoje.
  published,
}

/// [env] é o app mostrado (produção ou dev); [mode], a versão dele.
/// [version] muda a cada recarga: o simulador recria o app quando ela muda,
/// e o app recarrega os menus da API. [url] é o endereço carregado (null
/// enquanto o token de pré-visualização é gerado, ou se deu [error]).
/// [expired] indica que o token do rascunho aberto venceu: o app continua
/// carregado, mas só volta a ler o rascunho depois de recarregar.
class SimulatorState extends Equatable {
  final AppEnvironment env;
  final SimulatorMode mode;
  final int version;
  final String? url;
  final String? error;
  final bool expired;

  const SimulatorState({
    this.env = AppEnvironment.production,
    this.mode = SimulatorMode.draft,
    this.version = 0,
    this.url,
    this.error,
    this.expired = false,
  });

  bool get loading => url == null && error == null;

  @override
  List<Object?> get props => [env, mode, version, url, error, expired];
}
