import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/simulator_apps.dart';
import '../cubits/simulator_cubit.dart';
import '../cubits/simulator_state.dart';
import 'widgets/app_frame.dart';

/// O app de produção ou o de dev (botões "Produção | Dev") dentro de uma
/// moldura de celular, na versão em rascunho ou na publicada (botões
/// "Rascunho | Publicado"; o rascunho só no app deste ambiente). Só recarrega
/// pelo botão "Recarregar" (ou ao trocar esses botões), nunca sozinho, para
/// não reiniciar o app no meio de uma navegação. Quando o token de
/// pré-visualização do rascunho vence, um aviso acima do celular pede para
/// recarregar.
class SimulatorView extends StatelessWidget {
  const SimulatorView({super.key});

  /// Apps de produção e de dev, e qual é o deste ambiente; vêm dos
  /// `--dart-define` `APP_ENV`, `APP_URL`, `APP_URL_PROD` e `APP_URL_DEV`.
  static final apps = SimulatorApps.fromEnvironment();

  static const envToggleKey = Key('simulator-env');
  static const modeToggleKey = Key('simulator-mode');

  static const draftUnavailableMessage = 'Rascunho só no ambiente deste admin';

  static const expiredNoticeKey = Key('simulator-expired');
  static const expiredMessage =
      'Pré-visualização expirada — recarregue o simulador';

  /// Mesmo tamanho lógico do `DeviceFrame` do app.
  static const screenSize = Size(390, 844);

  static const _bezel = 12.0;
  static const _screenRadius = 44.0;

  @override
  Widget build(BuildContext context) {
    // Um diálogo aberto por cima (formulário, confirmação) não é a rota
    // atual: o iframe pegaria os cliques que caem sobre ele, então uma
    // camada os devolve ao Flutter.
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true);

    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            Text('Simulador', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Recarregar',
              onPressed: () => context.read<SimulatorCubit>().reload(),
            ),
          ],
        ),
        BlocBuilder<SimulatorCubit, SimulatorState>(
          buildWhen: (previous, state) =>
              previous.env != state.env || previous.mode != state.mode,
          builder: (context, state) {
            final cubit = context.read<SimulatorCubit>();
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                SegmentedButton<AppEnvironment>(
                  key: envToggleKey,
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: [
                    for (final env in AppEnvironment.values)
                      ButtonSegment(
                        value: env,
                        label: Text(env.label),
                        tooltip: cubit.apps.urlOf(env),
                      ),
                  ],
                  selected: {state.env},
                  onSelectionChanged: (envs) => cubit.setEnv(envs.first),
                ),
                SegmentedButton<SimulatorMode>(
                  key: modeToggleKey,
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: [
                    ButtonSegment(
                      value: SimulatorMode.draft,
                      label: const Text('Rascunho'),
                      enabled: cubit.draftAvailable,
                      tooltip: cubit.draftAvailable
                          ? null
                          : draftUnavailableMessage,
                    ),
                    const ButtonSegment(
                      value: SimulatorMode.published,
                      label: Text('Publicado'),
                    ),
                  ],
                  selected: {state.mode},
                  onSelectionChanged: (modes) => cubit.setMode(modes.first),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        BlocBuilder<SimulatorCubit, SimulatorState>(
          buildWhen: (previous, state) => previous.env != state.env,
          builder: (context, state) => _EnvChip(
            env: state.env,
            url: context.read<SimulatorCubit>().apps.urlOf(state.env),
          ),
        ),
        BlocBuilder<SimulatorCubit, SimulatorState>(
          buildWhen: (previous, state) => previous.expired != state.expired,
          builder: (context, state) => state.expired
              ? const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: _ExpiredNotice(),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FittedBox(
            child: Container(
              padding: const EdgeInsets.all(_bezel),
              decoration: BoxDecoration(
                color: const Color(0xFF111111),
                borderRadius: BorderRadius.circular(_screenRadius + _bezel),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_screenRadius),
                child: SizedBox.fromSize(
                  size: screenSize,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: BlocBuilder<SimulatorCubit, SimulatorState>(
                          builder: (context, state) => switch (state) {
                            SimulatorState(:final url?) => AppFrame(
                              key: ValueKey(state.version),
                              url: url,
                            ),
                            SimulatorState(:final error?) => _Error(error),
                            _ => const ColoredBox(
                              color: Colors.white,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          },
                        ),
                      ),
                      if (covered)
                        Positioned.fill(
                          child: PointerInterceptor(
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        BlocBuilder<SimulatorCubit, SimulatorState>(
          buildWhen: (previous, state) =>
              previous.env != state.env || previous.mode != state.mode,
          builder: (context, state) => Text(
            switch (state.mode) {
              SimulatorMode.draft =>
                'Rascunho: inclui o que ainda não foi publicado. '
                    'Toque em recarregar para ver as mudanças salvas.',
              _ when !context.read<SimulatorCubit>().draftAvailable =>
                'Publicado: o que o app mostra hoje. '
                    '$draftUnavailableMessage.',
              _ => 'Publicado: o que o app mostra hoje.',
            },
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Aviso de token de pré-visualização vencido, fora do celular (o iframe
/// pegaria os cliques de um aviso por cima dele).
class _ExpiredNotice extends StatelessWidget {
  const _ExpiredNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: SimulatorView.expiredNoticeKey,
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_off_outlined, color: AppColors.warning),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              SimulatorView.expiredMessage,
              style: TextStyle(color: AppColors.warning),
            ),
          ),
          TextButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Recarregar'),
            onPressed: () => context.read<SimulatorCubit>().reload(),
          ),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  final String message;

  const _Error(this.message);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.error),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.read<SimulatorCubit>().reload(),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Qual app está no simulador: produção em azul, dev em laranja (como o
/// selo do ícone do app de dev).
class _EnvChip extends StatelessWidget {
  final AppEnvironment env;
  final String url;

  const _EnvChip({required this.env, required this.url});

  @override
  Widget build(BuildContext context) {
    final color = switch (env) {
      AppEnvironment.production => AppColors.primary,
      AppEnvironment.development => AppColors.devBadge,
    };
    final host = Uri.tryParse(url)?.host ?? url;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            env.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            host,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
