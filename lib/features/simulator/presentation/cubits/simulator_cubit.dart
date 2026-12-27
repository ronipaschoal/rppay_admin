import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/preview_token_entity.dart';
import '../../domain/repositories/preview_repository.dart';
import 'simulator_state.dart';

/// Controla o que o simulador carrega e quando recarrega o app.
///
/// Mostra sempre o app do ambiente deste admin ([appUrl]). No modo
/// rascunho, gera um token de pré-visualização e carrega
/// `appUrl?preview=<token>`.
///
/// Só recarrega por ação de quem usa o admin ([reload], [setMode]), nunca
/// sozinho, para não reiniciar o app no meio de uma
/// navegação. Quando o token vence, o estado passa a
/// [SimulatorState.expired] (o simulador mostra um aviso), sem gerar outro
/// token nem recarregar; o próximo carregamento gera um token novo.
class SimulatorCubit extends Cubit<SimulatorState> {
  final PreviewRepository repository;

  /// O app deste ambiente (o da mesma API deste admin).
  final String appUrl;

  /// Um token que vence em menos que isto não é reaproveitado: o próximo
  /// carregamento gera outro.
  final Duration refreshBefore;
  final DateTime Function() _now;

  PreviewTokenEntity? _token;
  Timer? _expiryTimer;

  SimulatorCubit({
    required this.repository,
    required this.appUrl,
    this.refreshBefore = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const SimulatorState());

  /// Primeiro carregamento, no modo atual.
  Future<void> start() => _load(state.mode);

  Future<void> reload() => _load(state.mode);

  Future<void> setMode(SimulatorMode mode) async {
    if (mode != state.mode) await _load(mode);
  }

  Future<void> _load(SimulatorMode mode) async {
    final version = state.version + 1;
    if (mode == SimulatorMode.published) {
      emit(SimulatorState(mode: mode, version: version, url: appUrl));
      return;
    }
    emit(SimulatorState(mode: mode, version: state.version));
    bool stale() => isClosed || state.mode != mode;
    try {
      final token = await _validToken();
      if (stale()) return;
      emit(
        SimulatorState(mode: mode, version: version, url: previewUrl(token)),
      );
    } catch (e) {
      if (stale()) return;
      emit(
        SimulatorState(
          mode: mode,
          version: state.version,
          error: 'Não foi possível abrir o rascunho: $e',
        ),
      );
    }
  }

  /// [appUrl] com `preview=<token>` na query.
  String previewUrl(PreviewTokenEntity token) {
    final uri = Uri.parse(appUrl);
    return uri
        .replace(
          queryParameters: {...uri.queryParameters, 'preview': token.token},
        )
        .toString();
  }

  /// O token atual, se ainda vale por mais de [refreshBefore]; senão, um
  /// novo.
  Future<PreviewTokenEntity> _validToken() async {
    final token = _token;
    if (token != null && token.expiresAt.difference(_now()) > refreshBefore) {
      return token;
    }
    final fresh = _token = await repository.createToken();
    _watchExpiry(fresh);
    return fresh;
  }

  /// Quando [token] vence, marca o rascunho aberto como expirado. Só muda
  /// o estado: não gera token nem recarrega o app.
  void _watchExpiry(PreviewTokenEntity token) {
    _cancelExpiry();
    // Ao menos [refreshBefore] de espera: com o relógio local adiantado, o
    // token pareceria vencido assim que chega.
    var wait = token.expiresAt.difference(_now());
    if (wait < refreshBefore) wait = refreshBefore;
    _expiryTimer = Timer(wait, () {
      if (isClosed || !identical(_token, token)) return;
      _token = null;
      final current = state;
      if (current.mode == SimulatorMode.draft && current.url != null) {
        emit(
          SimulatorState(
            mode: current.mode,
            version: current.version,
            url: current.url,
            expired: true,
          ),
        );
      }
    });
  }

  void _cancelExpiry() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  @override
  Future<void> close() {
    _cancelExpiry();
    return super.close();
  }
}
