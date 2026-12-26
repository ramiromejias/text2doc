import 'package:material_ui/material_ui.dart';

import '../domain/document.dart';
import '../domain/document_failure.dart';
import '../domain/document_repository.dart';
import 'document_name_field.dart';

/// Devuelve el documento renombrado o `null` si se cancela.
Future<DocumentRef?> showRenameDialog(
  BuildContext context, {
  required DocumentRepository repository,
  required DocumentRef document,
}) => showDialog<DocumentRef>(
  context: context,
  builder: (_) => _RenameDialog(repository: repository, document: document),
);

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.repository, required this.document});

  final DocumentRepository repository;
  final DocumentRef document;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _nameController = TextEditingController.fromValue(
    selectedText(widget.document.name),
  );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final renamed = await widget.repository.rename(
        widget.document,
        _nameController.text,
      );
      if (mounted) Navigator.of(context).pop(renamed);
    } on DocumentFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Renombrar documento'),
      scrollable: true,
      content: DocumentNameField(
        controller: _nameController,
        error: _error,
        onSubmitted: _busy ? null : _submit,
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Renombrar'),
        ),
      ],
    ),
  );
}
