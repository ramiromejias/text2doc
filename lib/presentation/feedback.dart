import 'package:material_ui/material_ui.dart';

import '../domain/document_failure.dart';

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showUndo(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(label: 'Deshacer', onPressed: onUndo),
      ),
    );
}

/// Ejecuta [action] y muestra los fallos previstos. Devuelve `false` si falla.
Future<bool> runWithFeedback(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on DocumentFailure catch (failure) {
    if (context.mounted) showMessage(context, failure.message);
    return false;
  }
}
