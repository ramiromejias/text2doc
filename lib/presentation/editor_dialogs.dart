import 'package:material_ui/material_ui.dart';

enum UnsavedChangesChoice { save, discard }

enum FormattingLossChoice { saveCopy, overwrite }

/// Devuelve `null` si el usuario cancela.
Future<UnsavedChangesChoice?> askAboutUnsavedChanges(BuildContext context) =>
    _ask(
      context,
      title: 'Hay cambios sin guardar',
      message: '¿Quieres guardarlos antes de salir?',
      secondary: (UnsavedChangesChoice.discard, 'Descartar'),
      primary: (UnsavedChangesChoice.save, 'Guardar'),
    );

/// Devuelve `null` si el usuario cancela.
Future<FormattingLossChoice?> askAboutFormattingLoss(BuildContext context) =>
    _ask(
      context,
      title: 'Se perdería el formato',
      message:
          'Este documento se guardó con otro programa, como Word. La app solo '
          'maneja texto simple: si lo sobrescribes, se perderán el formato, '
          'las imágenes y las tablas.',
      secondary: (FormattingLossChoice.overwrite, 'Sobrescribir'),
      primary: (FormattingLossChoice.saveCopy, 'Guardar copia'),
    );

Future<T?> _ask<T>(
  BuildContext context, {
  required String title,
  required String message,
  required (T, String) secondary,
  required (T, String) primary,
}) => showDialog<T>(
  context: context,
  builder: (context) {
    void close([T? choice]) => Navigator.of(context).pop(choice);
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: close, child: const Text('Cancelar')),
        TextButton(
          onPressed: () => close(secondary.$1),
          child: Text(secondary.$2),
        ),
        FilledButton(
          onPressed: () => close(primary.$1),
          child: Text(primary.$2),
        ),
      ],
    );
  },
);
