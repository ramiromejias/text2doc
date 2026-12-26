import 'package:material_ui/material_ui.dart';

import '../domain/document.dart';
import '../domain/document_failure.dart';
import '../domain/document_naming.dart';
import '../domain/document_repository.dart';
import 'document_name_field.dart';

/// Pide nombre y carpeta y crea el documento. Devuelve `null` si se cancela.
Future<DocumentRef?> showSaveAsDialog(
  BuildContext context, {
  required DocumentRepository repository,
  required String text,
}) => showDialog<DocumentRef>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _SaveAsDialog(repository: repository, text: text),
);

class _SaveAsDialog extends StatefulWidget {
  const _SaveAsDialog({required this.repository, required this.text});

  final DocumentRepository repository;
  final String text;

  @override
  State<_SaveAsDialog> createState() => _SaveAsDialogState();
}

class _SaveAsDialogState extends State<_SaveAsDialog> {
  final _nameController = TextEditingController();
  DocumentFolder? _folder;
  String _suggestedName = '';
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run(_loadFolder);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Los errores se muestran en el diálogo para no perder lo escrito.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DocumentFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadFolder() async {
    final folder = await widget.repository.currentFolder();
    final documents = folder == null
        ? const <DocumentRef>[]
        : await widget.repository.list();
    if (!mounted) return;
    setState(() => _folder = folder);
    _suggestName(nextDefaultName(documents.map((document) => document.name)));
  }

  /// Respeta el nombre si el usuario ya lo cambió.
  void _suggestName(String name) {
    if (_nameController.text == _suggestedName) {
      _nameController.value = selectedText(name);
    }
    _suggestedName = name;
  }

  Future<void> _changeFolder() async {
    if (await widget.repository.chooseFolder() != null) await _loadFolder();
  }

  Future<void> _submit() async {
    final document = await widget.repository.create(
      _nameController.text,
      widget.text,
    );
    if (mounted) Navigator.of(context).pop(document);
  }

  @override
  Widget build(BuildContext context) {
    final canSave = !_busy && _folder != null;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Guardar documento'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DocumentNameField(
              controller: _nameController,
              error: _error,
              onSubmitted: canSave ? () => _run(_submit) : null,
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.folder_outlined),
              title: Text(_folder?.name ?? 'Sin carpeta'),
              trailing: TextButton(
                onPressed: _busy ? null : () => _run(_changeFolder),
                child: const Text('Cambiar'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: canSave ? () => _run(_submit) : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
