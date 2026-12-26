import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_icons.dart';
import '../crud/crud_repository.dart';
import '../network/api_client.dart';
import 'form_fields.dart';

/// Um campo comparado no diff de publicação. [text] é o valor legível (e o
/// que decide se o campo mudou; `null` = campo vazio); [view] desenha o valor
/// com mais detalhe (ícone, amostra de cor...), se houver.
class DiffField<T> {
  final String label;
  final String? Function(T item) text;
  final Widget Function(T item)? view;

  const DiffField(this.label, this.text, {this.view});

  /// Nome de ícone do app, mostrado com o ícone.
  static DiffField<T> icon<T>(String label, String? Function(T item) name) =>
      DiffField<T>(
        label,
        name,
        view: (item) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.of(name(item)).$1, size: 18),
            const SizedBox(width: 6),
            Flexible(child: Text(name(item) ?? '')),
          ],
        ),
      );

  /// Cor `#RRGGBB`, mostrada com uma amostra.
  static DiffField<T> color<T>(String label, String? Function(T item) hex) =>
      DiffField<T>(
        label,
        hex,
        view: (item) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: ColorField.parse(hex(item)),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(width: 6),
            Text(hex(item) ?? ''),
          ],
        ),
      );

  /// Posição na lista, contando do 1.
  static DiffField<T> position<T extends CrudEntity>() =>
      DiffField<T>('Posição', (item) => '${item.position + 1}');

  static DiffField<T> active<T extends CrudEntity>() =>
      DiffField<T>('Visível no app', (item) => item.active ? 'Sim' : 'Não');
}

/// Etiqueta do [DraftStatus] de um item; nada quando está publicado.
class DraftStatusChip extends StatelessWidget {
  final DraftStatus status;

  const DraftStatusChip(this.status, {super.key});

  static const labels = {
    DraftStatus.created: 'Novo',
    DraftStatus.modified: 'Alterado',
    DraftStatus.deleted: 'Exclusão pendente',
  };

  static const _colors = {
    DraftStatus.created: AppColors.success,
    DraftStatus.modified: AppColors.warning,
    DraftStatus.deleted: AppColors.error,
  };

  @override
  Widget build(BuildContext context) {
    final label = labels[status];
    if (label == null) return const SizedBox.shrink();
    final color = _colors[status]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Diff lado a lado, campo a campo, entre a versão publicada (esquerda) e o
/// rascunho (direita), no estilo do GitHub: o valor antigo de um campo
/// alterado em vermelho e o novo em verde. Item novo ([published] null): só
/// verde; exclusão ([draft] null): só vermelho. Campos sem alteração ficam
/// recolhidos, em cinza.
class DraftDiffTable<T> extends StatelessWidget {
  final T? published;
  final T? draft;
  final List<DiffField<T>> fields;

  const DraftDiffTable({
    super.key,
    required this.published,
    required this.draft,
    required this.fields,
  });

  String? _text(DiffField<T> field, T? item) =>
      item == null ? null : field.text(item);

  @override
  Widget build(BuildContext context) {
    // Campos vazios dos dois lados (ex.: rótulo de um divisor) não aparecem.
    final visible = [
      for (final field in fields)
        if (_text(field, published) != null || _text(field, draft) != null)
          field,
    ];
    final changed = [
      for (final field in visible)
        if (published == null ||
            draft == null ||
            _text(field, published) != _text(field, draft))
          field,
    ];
    final unchanged = [
      for (final field in visible)
        if (!changed.contains(field)) field,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _header(context),
        for (final field in changed) _row(context, field, changed: true),
        if (unchanged.isNotEmpty)
          Theme(
            // Sem as linhas que o ExpansionTile desenha ao abrir.
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 8),
              childrenPadding: EdgeInsets.zero,
              title: Text(
                unchanged.length == 1
                    ? '1 campo sem alteração'
                    : '${unchanged.length} campos sem alteração',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              children: [
                for (final field in unchanged)
                  _row(context, field, changed: false),
              ],
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: _labelWidth,
            child: Text('Campo', style: style),
          ),
          Expanded(
            child: Row(
              children: [
                // Alinhado ao texto das células (que têm padding de 8).
                const SizedBox(width: 8),
                Text('Publicado', style: style),
                if (published == null) ...[
                  const SizedBox(width: 8),
                  const _Tag('Novo', AppColors.success),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                const SizedBox(width: 8),
                Text('Rascunho', style: style),
                if (draft == null) ...[
                  const SizedBox(width: 8),
                  const _Tag('Exclusão', AppColors.error),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _labelWidth = 120.0;

  Widget _row(
    BuildContext context,
    DiffField<T> field, {
    required bool changed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _labelWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  field.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: changed ? null : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _cell(
                field,
                published,
                changed ? _Side.removed : _Side.unchanged,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _cell(
                field,
                draft,
                changed ? _Side.added : _Side.unchanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(DiffField<T> field, T? item, _Side side) {
    final text = _text(field, item);
    // Lado ausente (item novo ou excluído) ou campo vazio: só um traço.
    final empty = text == null;
    final (background, foreground) = switch (side) {
      _ when empty => (Colors.transparent, AppColors.textSecondary),
      _Side.removed => (AppColors.diffRemovedBackground, AppColors.diffRemoved),
      _Side.added => (AppColors.diffAddedBackground, AppColors.diffAdded),
      _Side.unchanged => (Colors.transparent, AppColors.textSecondary),
    };
    return Container(
      key: side == _Side.unchanged || empty
          ? null
          : ValueKey('diff-${side.name}-${field.label}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.centerLeft,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: foreground),
        child: empty
            ? const Text('—')
            : Opacity(
                opacity: side == _Side.unchanged ? 0.7 : 1,
                child: field.view?.call(item as T) ?? Text(text),
              ),
      ),
    );
  }
}

enum _Side { removed, added, unchanged }

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}

/// Diálogo "Publicar": mostra o [DraftDiffTable] do item e publica ao
/// confirmar. [onPublish] devolve `null` se publicou (o diálogo fecha) ou o
/// erro (mostrado no diálogo).
class PublishDialog<T extends CrudEntity> extends StatefulWidget {
  final T item;
  final String title;
  final List<DiffField<T>> fields;
  final Future<ApiException?> Function() onPublish;

  const PublishDialog({
    super.key,
    required this.item,
    required this.title,
    required this.fields,
    required this.onPublish,
  });

  @override
  State<PublishDialog<T>> createState() => _PublishDialogState<T>();
}

class _PublishDialogState<T extends CrudEntity>
    extends State<PublishDialog<T>> {
  bool _publishing = false;
  String? _error;

  Future<void> _publish() async {
    setState(() {
      _publishing = true;
      _error = null;
    });
    final error = await widget.onPublish();
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _publishing = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final deleting = item.status == DraftStatus.deleted;
    return AlertDialog(
      title: Text('Publicar "${widget.title}"?'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                deleting
                    ? 'O item será removido do app.'
                    : 'O app passará a mostrar o rascunho deste item.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              DraftDiffTable<T>(
                published: item.published as T?,
                draft: deleting ? null : item,
                fields: widget.fields,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _publishing ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _publishing ? null : _publish,
          icon: _publishing
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.publish),
          label: const Text('Publicar'),
        ),
      ],
    );
  }
}
