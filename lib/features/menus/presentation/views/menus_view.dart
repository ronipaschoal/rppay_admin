import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/crud_list_view.dart';
import '../../../../core/widgets/draft_diff.dart';
import '../../data/repositories/menus_repository_impl.dart';
import '../../domain/entities/menu_entity.dart';
import '../cubits/menus_cubit.dart';
import 'menu_form_dialog.dart';

class MenusPage extends StatelessWidget {
  const MenusPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MenusCubit(
        repository: MenusRepositoryImpl(api: context.read<ApiClient>()),
      )..load(),
      child: const MenusView(),
    );
  }
}

class MenusView extends StatelessWidget {
  const MenusView({super.key});

  static const typeLabels = {
    MenuType.page: 'Página do app',
    MenuType.webview: 'Página web',
    MenuType.drawer: 'Abre o menu lateral',
  };

  /// Campos comparados no diálogo de publicação.
  static final diffFields = <DiffField<MenuEntity>>[
    DiffField('Tipo', (menu) => typeLabels[menu.type]),
    DiffField('Rótulo', (menu) => menu.label),
    DiffField.icon('Ícone', (menu) => menu.icon),
    DiffField(
      'Página',
      (menu) => menu.type == MenuType.page
          ? AppRoutes.pages[menu.route] ?? menu.route
          : null,
    ),
    DiffField('Url', (menu) => menu.type == MenuType.webview ? menu.url : null),
    DiffField.position(),
    DiffField.active(),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MenusCubit>();
    return CrudListView<MenuEntity>(
      cubit: cubit,
      emptyMessage: 'Nenhum menu cadastrado',
      addLabel: 'Novo menu',
      leading: (menu) => Icon(AppIcons.of(menu.icon).$1),
      title: (menu) => menu.label,
      subtitle: (menu) => switch (menu.type) {
        MenuType.page =>
          '${typeLabels[menu.type]}: '
              '${AppRoutes.pages[menu.route] ?? menu.route}',
        MenuType.webview => '${typeLabels[menu.type]}: ${menu.url}',
        MenuType.drawer => typeLabels[menu.type],
      },
      diffFields: diffFields,
      openForm: (context, menu) => showDialog<void>(
        context: context,
        builder: (_) => MenuFormDialog(cubit: cubit, initial: menu),
      ),
    );
  }
}
