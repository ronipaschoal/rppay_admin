import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../drawer_items/presentation/views/drawer_items_view.dart';
import '../../../menus/presentation/views/menus_view.dart';

/// Abas "Barra inferior" e "Menu lateral", com o botão de sair.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('RP Pay Admin'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sair',
              onPressed: () => context.read<AuthCubit>().logout(),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(
                icon: Icon(Icons.call_to_action_outlined),
                text: 'Barra inferior',
              ),
              Tab(icon: Icon(Icons.menu_open), text: 'Menu lateral'),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: const TabBarView(children: [MenusPage(), DrawerItemsPage()]),
          ),
        ),
      ),
    );
  }
}
