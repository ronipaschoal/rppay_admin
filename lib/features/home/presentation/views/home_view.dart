import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../drawer_items/presentation/views/drawer_items_view.dart';
import '../../../menus/presentation/views/menus_view.dart';
import '../../../simulator/data/repositories/preview_repository_impl.dart';
import '../../../simulator/presentation/cubits/simulator_cubit.dart';
import '../../../simulator/presentation/views/simulator_view.dart';

/// Abas "Barra inferior" e "Menu lateral", o simulador do app e o botão de
/// sair.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  /// Largura a partir da qual o simulador fica ao lado das listas; abaixo
  /// dela, abre pelo botão "Simular".
  static const sideBySideWidth = 1200.0;

  static const _listsMaxWidth = 900.0;
  static const _simulatorWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SimulatorCubit(
        repository: PreviewRepositoryImpl(api: context.read<ApiClient>()),
        appUrl: SimulatorView.appUrl,
      )..start(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sideBySide = constraints.maxWidth >= sideBySideWidth;
          return DefaultTabController(
            length: 2,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('RP Pay Admin'),
                actions: [
                  if (!sideBySide)
                    Builder(
                      builder: (context) => IconButton(
                        icon: const Icon(Icons.phone_iphone),
                        tooltip: 'Simular',
                        onPressed: () => _openSimulator(context),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.logout),
                    tooltip: 'Sair',
                    onPressed: () => context.read<AuthCubit>().logout(),
                  ),
                ],
              ),
              body: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _listsMaxWidth,
                        ),
                        child: const Column(
                          children: [
                            TabBar(
                              tabs: [
                                Tab(
                                  icon: Icon(Icons.call_to_action_outlined),
                                  text: 'Barra inferior',
                                ),
                                Tab(
                                  icon: Icon(Icons.menu_open),
                                  text: 'Menu lateral',
                                ),
                              ],
                            ),
                            Expanded(
                              child: TabBarView(
                                children: [MenusPage(), DrawerItemsPage()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (sideBySide)
                    const SizedBox(
                      width: _simulatorWidth,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(8, 8, 24, 16),
                        child: SimulatorView(),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openSimulator(BuildContext context) {
    final cubit = context.read<SimulatorCubit>();
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            width: _simulatorWidth,
            height: 900,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  const Expanded(child: SimulatorView()),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
