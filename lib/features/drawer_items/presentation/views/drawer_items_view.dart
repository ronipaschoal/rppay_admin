import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/crud_list_view.dart';
import '../../../../core/widgets/draft_diff.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../data/repositories/drawer_items_repository_impl.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../cubits/drawer_items_cubit.dart';
import 'drawer_item_form_dialog.dart';

class DrawerItemsPage extends StatelessWidget {
  const DrawerItemsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DrawerItemsCubit(
        repository: DrawerItemsRepositoryImpl(api: context.read<ApiClient>()),
      )..load(),
      child: const DrawerItemsView(),
    );
  }
}

class DrawerItemsView extends StatelessWidget {
  const DrawerItemsView({super.key});

  static const kindLabels = {
    DrawerItemKind.item: 'Item',
    DrawerItemKind.section: 'Título de seção',
    DrawerItemKind.divider: 'Divisor',
  };

  static const actionLabels = {
    DrawerItemAction.tab: 'Abrir aba do app',
    DrawerItemAction.webview: 'Abrir página web no app',
    DrawerItemAction.externalLink: 'Abrir link fora do app',
    DrawerItemAction.snackbar: 'Mostrar mensagem',
    DrawerItemAction.logout: 'Sair da conta',
  };

  /// Campos comparados no diálogo de publicação.
  static final diffFields = <DiffField<DrawerItemEntity>>[
    DiffField('Tipo', (item) => kindLabels[item.kind]),
    DiffField('Rótulo', (item) => item.label),
    DiffField.icon('Ícone', (item) => item.icon),
    DiffField.color('Cor', (item) => item.color),
    DiffField('Ação', (item) => actionLabels[item.action]),
    DiffField(
      'Valor da ação',
      (item) => item.action == DrawerItemAction.tab
          ? AppRoutes.pages[item.actionValue] ?? item.actionValue
          : item.actionValue,
    ),
    DiffField.position(),
    DiffField.active(),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DrawerItemsCubit>();
    return CrudListView<DrawerItemEntity>(
      cubit: cubit,
      emptyMessage: 'Nenhum item cadastrado',
      addLabel: 'Novo item',
      leading: (item) => switch (item.kind) {
        DrawerItemKind.item => Icon(
          AppIcons.of(item.icon).$1,
          color: ColorField.parse(item.color),
        ),
        DrawerItemKind.section => const Icon(Icons.title),
        DrawerItemKind.divider => const Icon(Icons.horizontal_rule),
      },
      title: (item) => switch (item.kind) {
        DrawerItemKind.divider => '— Divisor —',
        _ => item.label ?? '',
      },
      subtitle: (item) => switch (item.action) {
        null => kindLabels[item.kind],
        DrawerItemAction.logout => actionLabels[item.action],
        DrawerItemAction.tab =>
          '${actionLabels[item.action]}: '
              '${AppRoutes.pages[item.actionValue] ?? item.actionValue}',
        final action => '${actionLabels[action]}: ${item.actionValue}',
      },
      diffFields: diffFields,
      openForm: (context, item) => showDialog<void>(
        context: context,
        builder: (_) => DrawerItemFormDialog(cubit: cubit, initial: item),
      ),
    );
  }
}
