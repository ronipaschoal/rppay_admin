import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constants/app_colors.dart';
import '../crud/crud_cubit.dart';
import '../crud/crud_repository.dart';
import '../crud/crud_state.dart';

/// Lista editável dos itens de um [CrudCubit]: arrastar para reordenar,
/// chave para ativar/desativar, editar e excluir. [openForm] abre o
/// formulário de um item (null = novo).
class CrudListView<T extends CrudEntity> extends StatelessWidget {
  final CrudCubit<T> cubit;
  final String emptyMessage;
  final String addLabel;
  final Widget Function(T item) leading;
  final String Function(T item) title;
  final String? Function(T item) subtitle;
  final void Function(BuildContext context, T? item) openForm;

  const CrudListView({
    super.key,
    required this.cubit,
    required this.emptyMessage,
    required this.addLabel,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.openForm,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CrudCubit<T>, CrudState<T>>(
      bloc: cubit,
      listenWhen: (_, state) =>
          state is CrudSuccessState<T> && state.error != null,
      listener: (context, state) {
        final error = (state as CrudSuccessState<T>).error!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.error),
        );
      },
      builder: (context, state) {
        return Scaffold(
          floatingActionButton: state is CrudSuccessState<T>
              ? FloatingActionButton.extended(
                  onPressed: () => openForm(context, null),
                  icon: const Icon(Icons.add),
                  label: Text(addLabel),
                )
              : null,
          body: switch (state) {
            CrudSuccessState<T>(:final items) when items.isEmpty => Center(
              child: Text(emptyMessage),
            ),
            CrudSuccessState<T>(:final items) => _list(context, items),
            CrudErrorState<T>(:final message) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: cubit.load,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }

  Widget _list(BuildContext context, List<T> items) {
    return ReorderableListView.builder(
      // Espaço para o botão flutuante não cobrir o último item.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      buildDefaultDragHandles: false,
      itemCount: items.length,
      onReorderItem: cubit.move,
      itemBuilder: (context, index) {
        final item = items[index];
        final details = subtitle(item);
        return Card(
          key: ValueKey(item.id),
          child: ListTile(
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.drag_indicator),
                    ),
                  ),
                ),
                leading(item),
              ],
            ),
            title: Text(
              title(item),
              style: item.active
                  ? null
                  : const TextStyle(color: AppColors.textSecondary),
            ),
            subtitle: details == null
                ? null
                : Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => openForm(context, item),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: item.active ? 'Visível no app' : 'Oculto no app',
                  child: Switch(
                    value: item.active,
                    onChanged: (active) => cubit.setActive(item, active),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Editar',
                  onPressed: () => openForm(context, item),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Excluir',
                  onPressed: () => _confirmDelete(context, item),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, T item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text(
          '"${title(item)}" será removido do app. '
          'Para só escondê-lo, desligue a chave.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.delete(item);
  }
}
