import 'package:material_ui/material_ui.dart';

/// Texto ya seleccionado, para poder reemplazarlo al empezar a escribir.
TextEditingValue selectedText(String text) => TextEditingValue(
  text: text,
  selection: TextSelection(baseOffset: 0, extentOffset: text.length),
);

class DocumentNameField extends StatelessWidget {
  const DocumentNameField({
    required this.controller,
    required this.error,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: true,
    decoration: InputDecoration(
      labelText: 'Nombre',
      suffixText: '.docx',
      errorText: error,
      errorMaxLines: 3,
    ),
    onSubmitted: (_) => onSubmitted?.call(),
  );
}
