import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/preview_token_entity.dart';
import '../../domain/entities/simulator_apps.dart';
import '../../domain/repositories/preview_repository.dart';
import 'simulator_state.dart';

/// Controla o que o simulador carrega e quando recarrega o app.
///
/// Começa no app do ambiente deste admin ([SimulatorApps.home]) e pode
/// trocar para o do outro ambiente ([setEnv]). No modo rascunho, gera um
/// token de pré-visualização e carrega `appUrl?preview=<token>`.
///
/// Só recarrega por ação de quem usa o admin ([reload], [setMode],
/// [setEnv]), nunca sozinho, para não reiniciar o app no meio de uma
/// navegação. Quando o token vence, o estado passa a
/// [SimulatorState.expired] (o simulador mostra um aviso), sem gerar outro
/// token nem recarregar; o próximo carregamento gera um token novo.
///
/// O rascunho só existe no app deste ambiente (o token vem da API deste
/// admin): no outro, o simulador mostra o publicado, e volta ao modo
/// escolhido antes quando o app deste ambiente é selecionado de novo.
class SimulatorCubit extends Cubit<SimulatorState> {
  final PreviewRepository repository;
  final SimulatorApps apps;

  /// Um token que vence em menos que isto não é reaproveitado: o próximo
  /// carregamento gera outro.
  final Duration refreshBefore;
  final DateTime Function() _now;

  PreviewTokenEntity? _token;
  Timer? _expiryTimer;

  /// Modo escolhido para o app deste ambiente.
  SimulatorMode _homeMode = SimulatorMode.draft;

  SimulatorCubit({
    required this.repository,
    required this.apps,
    this.refreshBefore = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(SimulatorState(env: apps.home));

  /// Se o app mostrado pode estar em rascunho.
  bool get draftAvailable => apps.draftAvailable(state.env);

  /// Primeiro carregamento, no modo atual.
  Future<void> start() => _load(state.env, state.mode);

  Future<void> reload() => _load(state.env, state.mode);

  /// Troca o modo; o rascunho é ignorado fora do app deste ambiente.
  Future<void> setMode(SimulatorMode mode) async {
    if (mode == state.mode) return;
    if (mode == SimulatorMode.draft && !draftAvailable) return;
    _homeMode = mode;
    await _load(state.env, mode);
  }

  /// Troca o app mostrado (produção ou dev).
  Future<void> setEnv(AppEnvironment env) async {
    if (env == state.env) return;
    await _load(
      env,
      apps.draftAvailable(env) ? _homeMode : SimulatorMode.published,
    );
  }

  Future<void> _load(AppEnvironment env, SimulatorMode mode) async {
    final version = state.version + 1;
    if (mode == SimulatorMode.published) {
      emit(
        SimulatorState(
          env: env,
          mode: mode,
          version: version,
          url: apps.urlOf(env),
        ),
      );
      return;
    }
    emit(SimulatorState(env: env, mode: mode, version: state.version));
    bool stale() => isClosed || state.mode != mode || state.env != env;
    try {
      final token = await _validToken();
      if (stale()) return;
      emit(
        SimulatorState(
          env: env,
          mode: mode,
          version: version,
          url: previewUrl(token),
        ),
      );
    } catch (e) {
      if (stale()) return;
      emit(
        SimulatorState(
          env: env,
          mode: mode,
          version: state.version,
          error: 'Não foi possível abrir o rascunho: $e',
        ),
      );
    }
  }

  /// O app deste ambiente com `preview=<token>` na query.
  String previewUrl(PreviewTokenEntity token) {
    final uri = Uri.parse(apps.urlOf(apps.home));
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
            env: current.env,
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
