import 'package:equatable/equatable.dart';

/// Versão do app mostrada no simulador.
enum SimulatorMode {
  /// Rascunho: o app lê os menus com um token de pré-visualização.
  draft,

  /// O que o app mostra hoje.
  published,
}

/// [version] muda a cada recarga: o simulador recria o app quando ela muda,
/// e o app recarrega os menus da API. [url] é o endereço carregado (null
/// enquanto o token de pré-visualização é gerado, ou se deu [error]).
class SimulatorState extends Equatable {
  final SimulatorMode mode;
  final int version;
  final String? url;
  final String? error;

  const SimulatorState({
    this.mode = SimulatorMode.draft,
    this.version = 0,
    this.url,
    this.error,
  });

  bool get loading => url == null && error == null;

  @override
  List<Object?> get props => [mode, version, url, error];
}
