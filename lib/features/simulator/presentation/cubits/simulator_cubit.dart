import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/preview_token_entity.dart';
import '../../domain/repositories/preview_repository.dart';
import 'simulator_state.dart';

/// Controla o que o simulador carrega e quando recarrega o app.
///
/// No modo rascunho, gera um token de pré-visualização e carrega
/// `appUrl?preview=<token>`. Um pouco antes de o token vencer
/// ([refreshBefore]), gera outro e recarrega o app sozinho, para a
/// pré-visualização não expirar com o simulador aberto.
class SimulatorCubit extends Cubit<SimulatorState> {
  final PreviewRepository repository;
  final String appUrl;
  final Duration refreshBefore;
  final DateTime Function() _now;

  PreviewTokenEntity? _token;
  Timer? _refreshTimer;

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
      _cancelRefresh();
      emit(SimulatorState(mode: mode, version: version, url: appUrl));
      return;
    }
    emit(SimulatorState(mode: mode, version: state.version));
    try {
      final token = await _validToken();
      if (isClosed || state.mode != mode) return;
      emit(
        SimulatorState(mode: mode, version: version, url: previewUrl(token)),
      );
    } catch (e) {
      if (isClosed || state.mode != mode) return;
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
    _scheduleRefresh(fresh);
    return fresh;
  }

  void _scheduleRefresh(PreviewTokenEntity token) {
    _cancelRefresh();
    // Ao menos [refreshBefore] de espera: com o relógio local adiantado, o
    // token pareceria sempre vencido e o app recarregaria sem parar.
    var wait = token.expiresAt.difference(_now()) - refreshBefore;
    if (wait < refreshBefore) wait = refreshBefore;
    _refreshTimer = Timer(wait, () {
      _token = null;
      if (!isClosed && state.mode == SimulatorMode.draft) reload();
    });
  }

  void _cancelRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  Future<void> close() {
    _cancelRefresh();
    return super.close();
  }
}
