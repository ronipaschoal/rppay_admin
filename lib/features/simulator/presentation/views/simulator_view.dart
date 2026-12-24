import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import '../../../../core/constants/app_colors.dart';
import '../cubits/simulator_cubit.dart';
import '../cubits/simulator_state.dart';
import 'widgets/app_frame.dart';

/// O app publicado dentro de uma moldura de celular. Só recarrega pelo
/// botão "Recarregar", para não reiniciar o app no meio de uma navegação.
class SimulatorView extends StatelessWidget {
  const SimulatorView({super.key});

  /// Endereço do app; troque com `--dart-define=APP_URL=...`.
  static const appUrl = String.fromEnvironment(
    'APP_URL',
    defaultValue: 'https://rppay.ronipaschoal.com.br',
  );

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
                          builder: (context, state) => AppFrame(
                            key: ValueKey(state.version),
                            url: appUrl,
                          ),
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
        Text(
          'Toque em recarregar para ver as mudanças salvas.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
