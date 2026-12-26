import 'package:flutter/material.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/web_view_hosts.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../cubits/drawer_items_cubit.dart';
import 'drawer_items_view.dart';

/// Cria ([initial] null) ou edita um item do menu lateral.
class DrawerItemFormDialog extends StatefulWidget {
  final DrawerItemsCubit cubit;
  final DrawerItemEntity? initial;

  const DrawerItemFormDialog({super.key, required this.cubit, this.initial});

  @override
  State<DrawerItemFormDialog> createState() => _DrawerItemFormDialogState();
}

class _DrawerItemFormDialogState extends State<DrawerItemFormDialog> {
  late DrawerItemKind _kind = widget.initial?.kind ?? DrawerItemKind.item;
  late String? _icon = widget.initial?.icon;
  late String? _color = widget.initial?.color;
  late DrawerItemAction? _action = widget.initial?.action;
  late String? _route = widget.initial?.action == DrawerItemAction.tab
      ? widget.initial?.actionValue
      : null;
  late final _label = TextEditingController(text: widget.initial?.label);
  late final _value = TextEditingController(
    text: widget.initial?.action == DrawerItemAction.tab
        ? null
        : widget.initial?.actionValue,
  );

  @override
  void dispose() {
    _label.dispose();
    _value.dispose();
    super.dispose();
  }

  String? get _actionValue => switch (_action) {
    DrawerItemAction.tab => _route,
    DrawerItemAction.logout || null => null,
    _ => _value.text.trim(),
  };

  /// Recusa antes de chamar a API uma url que o app não abriria.
  Future<ApiException?> _save() async {
    if (_kind == DrawerItemKind.item && _action == DrawerItemAction.webview) {
      final error = WebViewHosts.validate(_value.text);
      if (error != null) {
        return ApiException('Dados inválidos', fields: {'actionValue': error});
      }
    }
    return widget.cubit.save(
      DrawerItemEntity(
        id: widget.initial?.id,
        kind: _kind,
        label: _label.text,
        icon: _icon,
        color: _color,
        action: _action,
        actionValue: _actionValue,
        active: widget.initial?.active ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: widget.initial == null ? 'Novo item' : 'Editar item',
      onSave: _save,
      fields: (errors) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionField<DrawerItemKind>(
            label: 'Tipo',
            value: _kind,
            options: DrawerItemsView.kindLabels,
            error: errors['kind'],
            onChanged: (kind) => setState(() => _kind = kind ?? _kind),
          ),
          if (_kind != DrawerItemKind.divider) ...[
            formGap,
            TextField(
              controller: _label,
              maxLength: 60,
              decoration: fieldDecoration('Texto', error: errors['label']),
            ),
            formGap,
            ColorField(
              value: _color,
              error: errors['color'],
              onChanged: (color) => setState(() => _color = color),
            ),
          ],
          if (_kind == DrawerItemKind.item) ...[
            formGap,
            IconField(
              value: _icon,
              error: errors['icon'],
              onChanged: (icon) => setState(() => _icon = icon),
            ),
            formGap,
            OptionField<DrawerItemAction>(
              label: 'Ação',
              value: _action,
              options: DrawerItemsView.actionLabels,
              error: errors['action'],
              onChanged: (action) => setState(() => _action = action),
            ),
            ..._actionValueField(errors['actionValue']),
          ],
        ],
      ),
    );
  }

  List<Widget> _actionValueField(String? error) {
    return switch (_action) {
      DrawerItemAction.tab => [
        formGap,
        OptionField<String>(
          label: 'Aba',
          value: _route,
          options: AppRoutes.pages,
          error: error,
          onChanged: (route) => setState(() => _route = route),
        ),
      ],
      DrawerItemAction.webview || DrawerItemAction.externalLink => [
        formGap,
        TextField(
          controller: _value,
          keyboardType: TextInputType.url,
          decoration: fieldDecoration(
            'Url',
            error: error,
            hint: _action == DrawerItemAction.webview
                ? WebViewHosts.helperText
                : 'Aceita {user.name}, {user.firstName}, {user.agency} e '
                      '{user.account}.',
          ),
        ),
      ],
      DrawerItemAction.snackbar => [
        formGap,
        TextField(
          controller: _value,
          maxLength: 200,
          decoration: fieldDecoration('Mensagem', error: error),
        ),
      ],
      DrawerItemAction.logout || null => const [],
    };
  }
}
