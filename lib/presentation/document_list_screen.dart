import 'package:material_ui/material_ui.dart';

import '../domain/document.dart';
import '../domain/document_repository.dart';
import '../domain/document_search.dart';
import 'editor_screen.dart';
import 'feedback.dart';
import 'rename_dialog.dart';

class DocumentListScreen extends StatefulWidget {
  const DocumentListScreen({required this.repository, super.key});

  final DocumentRepository repository;

  @override
  State<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends State<DocumentListScreen> {
  bool _loading = true;
  DocumentFolder? _folder;
  List<DocumentRef> _documents = const [];

  /// `null` si la búsqueda está cerrada.
  String? _query;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Los archivos pueden cambiar desde la PC mientras la app está en segundo
    // plano.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await runWithFeedback(context, () async {
      final folder = await widget.repository.currentFolder();
      final documents = folder == null
          ? const <DocumentRef>[]
          : await widget.repository.list();
      if (!mounted) return;
      setState(() {
        _folder = folder;
        _documents = documents;
      });
    });
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _chooseFolder() async {
    await runWithFeedback(context, widget.repository.chooseFolder);
    if (mounted) await _refresh();
  }

  Future<void> _open(DocumentRef document) async {
    DocumentContent? content;
    await runWithFeedback(context, () async {
      content = await widget.repository.read(document);
    });
    if (content != null) await _edit(document: document, content: content);
  }

  Future<void> _edit({DocumentRef? document, DocumentContent? content}) async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditorScreen(
          repository: widget.repository,
          document: document,
          content: content,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _rename(DocumentRef document) async {
    final renamed = await showRenameDialog(
      context,
      repository: widget.repository,
      document: document,
    );
    if (renamed != null && mounted) await _refresh();
  }

  Future<void> _delete(DocumentRef document) async {
    DeletedDocument? deleted;
    await runWithFeedback(context, () async {
      deleted = await widget.repository.delete(document);
    });
    if (!mounted) return;
    if (deleted case final deleted?) {
      showUndo(
        context,
        message: 'Se eliminó "${deleted.name}".',
        onUndo: () => _restore(deleted),
      );
    }
    await _refresh();
  }

  Future<void> _restore(DeletedDocument document) async {
    if (!mounted) return;
    await runWithFeedback(context, () => widget.repository.restore(document));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final folder = _folder;
    return PopScope(
      canPop: _query == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _search(null);
      },
      child: Scaffold(
        appBar: _query == null ? _titleBar(folder) : _searchBar(),
        floatingActionButton: folder == null
            ? null
            : FloatingActionButton.extended(
                onPressed: _edit,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo'),
              ),
        body: switch ((_loading, folder)) {
          (true, _) => const Center(child: CircularProgressIndicator()),
          (false, null) => _FolderRequest(onChoose: _chooseFolder),
          (false, final folder?) => RefreshIndicator(
            onRefresh: _refresh,
            child: _DocumentList(
              folder: folder,
              documents: searchByName(_documents, _query ?? ''),
              searching: _query != null,
              onOpen: _open,
              onRename: _rename,
              onDelete: _delete,
            ),
          ),
        },
      ),
    );
  }

  void _search(String? query) => setState(() => _query = query);

  AppBar _titleBar(DocumentFolder? folder) => AppBar(
    title: const Text('Documentos'),
    actions: [
      if (folder != null) ...[
        IconButton(
          tooltip: 'Buscar',
          icon: const Icon(Icons.search),
          onPressed: () => _search(''),
        ),
        IconButton(
          tooltip: 'Cambiar carpeta',
          icon: const Icon(Icons.folder_open),
          onPressed: _chooseFolder,
        ),
      ],
    ],
  );

  AppBar _searchBar() => AppBar(
    leading: IconButton(
      tooltip: 'Cerrar búsqueda',
      icon: const Icon(Icons.arrow_back),
      onPressed: () => _search(null),
    ),
    title: TextField(
      autofocus: true,
      textInputAction: TextInputAction.search,
      decoration: const InputDecoration(
        hintText: 'Buscar por nombre',
        border: InputBorder.none,
      ),
      onChanged: _search,
    ),
  );
}

class _FolderRequest extends StatelessWidget {
  const _FolderRequest({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/logo.png', width: 96, height: 96),
          const SizedBox(height: 16),
          const Text(
            'Elige la carpeta Documents para guardar ahí tus documentos. '
            'En la pantalla siguiente, toca "Usar esta carpeta".',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onChoose,
            child: const Text('Elegir carpeta'),
          ),
        ],
      ),
    ),
  );
}

class _DocumentList extends StatelessWidget {
  const _DocumentList({
    required this.folder,
    required this.documents,
    required this.searching,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  final DocumentFolder folder;
  final List<DocumentRef> documents;
  final bool searching;
  final ValueChanged<DocumentRef> onOpen;
  final ValueChanged<DocumentRef> onRename;
  final ValueChanged<DocumentRef> onDelete;

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: [
          Text(
            searching
                ? 'Ningún documento coincide con la búsqueda.'
                : 'No hay documentos en ${folder.name}.\n'
                      'Toca "Nuevo" y pega el texto.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    final localizations = MaterialLocalizations.of(context);
    return ListView.builder(
      // Deja sitio para el botón flotante.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: documents.length,
      itemBuilder: (context, index) {
        final document = documents[index];
        final date = localizations.formatMediumDate(document.modifiedAt);
        final time = localizations.formatTimeOfDay(
          TimeOfDay.fromDateTime(document.modifiedAt),
        );
        return ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(document.name),
          subtitle: Text('$date, $time'),
          onTap: () => onOpen(document),
          trailing: PopupMenuButton<ValueChanged<DocumentRef>>(
            tooltip: 'Opciones de ${document.name}',
            onSelected: (action) => action(document),
            itemBuilder: (_) => [
              PopupMenuItem(value: onRename, child: const Text('Renombrar')),
              PopupMenuItem(value: onDelete, child: const Text('Eliminar')),
            ],
          ),
        );
      },
    );
  }
}
