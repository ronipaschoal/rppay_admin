import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_icons.dart';
import '../network/api_client.dart';

/// Diálogo de formulário: [fields] e um botão Salvar que chama [onSave].
/// Se [onSave] devolver um erro, mostra a mensagem geral e mantém o diálogo
/// aberto; os erros por campo ficam em [ApiException.fields], para o
/// formulário mostrar em cada campo.
class FormDialog extends StatefulWidget {
  final String title;
  final Widget Function(Map<String, String> fieldErrors) fields;
  final Future<ApiException?> Function() onSave;

  const FormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
  });

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  bool _saving = false;
  ApiException? _error;

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await widget.onSave();
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.fields(error?.fields ?? const {}),
              // A mensagem geral só ajuda quando não há erro em um campo.
              if (error != null && error.fields.isEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  error.message,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

/// Espaço vertical padrão entre os campos dos formulários.
const formGap = SizedBox(height: 16);

InputDecoration fieldDecoration(String label, {String? error, String? hint}) {
  return InputDecoration(
    labelText: label,
    errorText: error,
    helperText: hint,
    helperMaxLines: 2,
    border: const OutlineInputBorder(),
  );
}

/// Lista suspensa de opções `valor → rótulo`.
class OptionField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;
  final String? error;

  const OptionField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: options.containsKey(value) ? value : null,
      decoration: fieldDecoration(label, error: error),
      items: [
        for (final MapEntry(:key, :value) in options.entries)
          DropdownMenuItem(value: key, child: Text(value)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Escolha de um ícone que o app conhece, com a prévia de cada um.
class IconField extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;

  const IconField({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: AppIcons.byName.containsKey(value) ? value : null,
      decoration: fieldDecoration('Ícone', error: error),
      items: [
        for (final MapEntry(:key, value: (icon, _)) in AppIcons.byName.entries)
          DropdownMenuItem(
            value: key,
            child: Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 12),
                Text(key),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// Cor opcional: uma paleta de sugestões e "Padrão" (sem cor).
class ColorField extends StatelessWidget {
  static const _palette = {
    '#1E88E5': 'Azul',
    '#00ACC1': 'Ciano',
    '#388E3C': 'Verde',
    '#F57C00': 'Laranja',
    '#D32F2F': 'Vermelho',
    '#757575': 'Cinza',
    '#212121': 'Preto',
  };

  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;

  const ColorField({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
  });

  static Color? parse(String? hex) {
    final value = hex == null || hex.length != 7
        ? null
        : int.tryParse(hex.substring(1), radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    // Uma cor salva fora da paleta continua selecionável.
    final options = {
      '': 'Padrão',
      ..._palette,
      if (value != null && !_palette.containsKey(value)) value!: value!,
    };
    return DropdownButtonFormField<String>(
      initialValue: value ?? '',
      decoration: fieldDecoration('Cor', error: error),
      items: [
        for (final MapEntry(:key, :value) in options.entries)
          DropdownMenuItem(
            value: key,
            child: Row(
              children: [
                Icon(
                  key.isEmpty ? Icons.format_color_reset : Icons.circle,
                  color: parse(key),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(value),
              ],
            ),
          ),
      ],
      onChanged: (color) => onChanged(color == '' ? null : color),
    );
  }
}
