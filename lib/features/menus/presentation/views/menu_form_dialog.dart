import 'package:flutter/material.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/web_view_hosts.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../domain/entities/menu_entity.dart';
import '../cubits/menus_cubit.dart';
import 'menus_view.dart';

/// Cria ([initial] null) ou edita um menu da barra inferior.
class MenuFormDialog extends StatefulWidget {
  final MenusCubit cubit;
  final MenuEntity? initial;

  const MenuFormDialog({super.key, required this.cubit, this.initial});

  @override
  State<MenuFormDialog> createState() => _MenuFormDialogState();
}

class _MenuFormDialogState extends State<MenuFormDialog> {
  late MenuType _type = widget.initial?.type ?? MenuType.page;
  late String? _icon = widget.initial?.icon;
  late String? _route = widget.initial?.route;
  late final _label = TextEditingController(text: widget.initial?.label);
  late final _url = TextEditingController(text: widget.initial?.url);

  @override
  void dispose() {
    _label.dispose();
    _url.dispose();
    super.dispose();
  }

  /// Recusa antes de chamar a API uma url que o app não abriria.
  Future<ApiException?> _save() async {
    if (_type == MenuType.webview) {
      final error = WebViewHosts.validate(_url.text);
      if (error != null) {
        return ApiException('Dados inválidos', fields: {'url': error});
      }
    }
    return widget.cubit.save(
      MenuEntity(
        id: widget.initial?.id,
        type: _type,
        label: _label.text,
        icon: _icon ?? '',
        route: _route,
        url: _url.text.trim(),
        active: widget.initial?.active ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: widget.initial == null ? 'Novo menu' : 'Editar menu',
      onSave: _save,
      fields: (errors) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionField<MenuType>(
            label: 'Tipo',
            value: _type,
            options: MenusView.typeLabels,
            error: errors['type'],
            onChanged: (type) => setState(() => _type = type ?? _type),
          ),
          formGap,
          TextField(
            controller: _label,
            maxLength: 40,
            decoration: fieldDecoration('Texto', error: errors['label']),
          ),
          formGap,
          IconField(
            value: _icon,
            error: errors['icon'],
            onChanged: (icon) => setState(() => _icon = icon),
          ),
          if (_type == MenuType.page) ...[
            formGap,
            OptionField<String>(
              label: 'Página',
              value: _route,
              options: AppRoutes.pages,
              error: errors['route'],
              onChanged: (route) => setState(() => _route = route),
            ),
          ],
          if (_type == MenuType.webview) ...[
            formGap,
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: fieldDecoration(
                'Url',
                error: errors['url'],
                hint: WebViewHosts.helperText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
