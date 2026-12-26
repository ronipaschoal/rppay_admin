import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constants/app_colors.dart';
import '../crud/crud_cubit.dart';
import '../crud/crud_repository.dart';
import '../crud/crud_state.dart';
import 'draft_diff.dart';

/// Lista editável dos itens de um [CrudCubit]: arrastar para reordenar,
/// chave para ativar/desativar, editar e excluir, tudo em rascunho. Itens
/// com rascunho mostram a etiqueta do status e os botões "Publicar" (abre o
/// diff de [diffFields]) e "Descartar". [openForm] abre o formulário de um
/// item (null = novo).
class CrudListView<T extends CrudEntity> extends StatelessWidget {
  final CrudCubit<T> cubit;
  final String emptyMessage;
  final String addLabel;
  final Widget Function(T item) leading;
  final String Function(T item) title;
  final String? Function(T item) subtitle;
  final void Function(BuildContext context, T? item) openForm;
  final List<DiffField<T>> diffFields;

  const CrudListView({
    super.key,
    required this.cubit,
    required this.emptyMessage,
    required this.addLabel,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.openForm,
    required this.diffFields,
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
        final deleted = item.status == DraftStatus.deleted;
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
                Opacity(opacity: deleted ? 0.4 : 1, child: leading(item)),
              ],
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    title(item),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: item.active && !deleted
                          ? null
                          : AppColors.textSecondary,
                      decoration: deleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (item.hasDraft) ...[
                  const SizedBox(width: 8),
                  DraftStatusChip(item.status),
                ],
              ],
            ),
            subtitle: details == null
                ? null
                : Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: deleted
                        ? const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          )
                        : null,
                  ),
            onTap: deleted ? null : () => openForm(context, item),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.hasDraft) ...[
                  TextButton.icon(
                    onPressed: () => _openPublish(context, item),
                    icon: const Icon(Icons.publish, size: 18),
                    label: const Text('Publicar'),
                  ),
                  if (deleted)
                    TextButton.icon(
                      onPressed: () => cubit.discard(item),
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text('Desfazer'),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.undo),
                      tooltip: 'Descartar rascunho',
                      onPressed: () => _confirmDiscard(context, item),
                    ),
                ],
                if (!deleted) ...[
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
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openPublish(BuildContext context, T item) {
    return showDialog<void>(
      context: context,
      builder: (_) => PublishDialog<T>(
        item: item,
        title: title(item),
        fields: diffFields,
        onPublish: () => cubit.publish(item),
      ),
    );
  }

  Future<void> _confirmDiscard(BuildContext context, T item) async {
    final isNew = item.status == DraftStatus.created;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar rascunho?'),
        content: Text(
          isNew
              ? '"${title(item)}" ainda não foi publicado e será apagado.'
              : 'As alterações de "${title(item)}" serão perdidas e o item '
                    'volta à versão publicada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.discard(item);
  }

  Future<void> _confirmDelete(BuildContext context, T item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text(
          item.status == DraftStatus.created
              ? '"${title(item)}" ainda não foi publicado e será apagado.'
              : '"${title(item)}" sai do app quando você publicar a '
                    'exclusão. Para só escondê-lo, desligue a chave.',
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
