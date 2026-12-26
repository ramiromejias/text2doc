import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/document.dart';
import '../domain/document_repository.dart';
import 'editor_dialogs.dart';
import 'feedback.dart';
import 'save_as_dialog.dart';

/// Editor de texto simple. Solo guarda cuando el usuario lo pide.
class EditorScreen extends StatefulWidget {
  const EditorScreen({
    required this.repository,
    this.document,
    this.content,
    super.key,
  });

  final DocumentRepository repository;

  /// `null` si el documento es nuevo.
  final DocumentRef? document;
  final DocumentContent? content;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final TextEditingController _controller;
  late DocumentRef? _document = widget.document;
  late String _savedText = widget.content?.text ?? '';
  late bool _editedElsewhere = widget.content?.editedElsewhere ?? false;
  bool _saving = false;

  bool get _hasChanges => _controller.text != _savedText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _savedText)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text ?? '';
    if (text.isEmpty) {
      showMessage(context, 'No hay texto copiado.');
      return;
    }
    final value = _controller.value;
    // Sin cursor todavía, se pega al final.
    final target = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    _controller.value = value
        .copyWith(selection: target, composing: TextRange.empty)
        .replaced(target, text);
  }

  /// Devuelve `true` si el texto quedó guardado.
  Future<bool> _save() async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      return await _saveToRepository();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _saveToRepository() async {
    final document = _document;
    if (document == null) return _saveAs();
    if (_editedElsewhere) {
      switch (await askAboutFormattingLoss(context)) {
        case FormattingLossChoice.saveCopy:
          return _saveAs();
        case FormattingLossChoice.overwrite:
          break;
        case null:
          return false;
      }
    }
    if (!mounted) return false;
    final text = _controller.text;
    final saved = await runWithFeedback(
      context,
      () => widget.repository.overwrite(document, text),
    );
    if (saved) _markSaved(document, text);
    return saved;
  }

  Future<bool> _saveAs() async {
    final text = _controller.text;
    final created = await showSaveAsDialog(
      context,
      repository: widget.repository,
      text: text,
    );
    if (created == null) return false;
    _markSaved(created, text);
    return true;
  }

  void _markSaved(DocumentRef document, String text) {
    if (!mounted) return;
    setState(() {
      _document = document;
      _savedText = text;
      _editedElsewhere = false;
    });
    showMessage(context, 'Guardado como "${document.name}".');
  }

  Future<void> _confirmExit() async {
    final navigator = Navigator.of(context);
    switch (await askAboutUnsavedChanges(context)) {
      case UnsavedChangesChoice.save:
        if (await _save() && mounted) navigator.pop();
      case UnsavedChangesChoice.discard:
        navigator.pop();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_hasChanges && !_saving,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_saving) _confirmExit();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(_document?.name ?? 'Documento nuevo'),
        actions: [
          IconButton(
            tooltip: 'Pegar',
            icon: const Icon(Icons.content_paste),
            onPressed: _saving ? null : _paste,
          ),
          TextButton(
            onPressed: _hasChanges && !_saving ? _save : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
      body: SafeArea(
        child: TextField(
          controller: _controller,
          readOnly: _saving,
          expands: true,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Pega o escribe el texto',
            border: InputBorder.none,
            contentPadding: EdgeInsets.all(16),
          ),
        ),
      ),
    ),
  );
}
