import 'package:flutter/services.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/document.dart';
import '../domain/document_codec.dart';
import '../domain/document_failure.dart';
import '../domain/document_naming.dart';
import '../domain/document_repository.dart';

/// Guarda archivos reales en una carpeta pública del móvil mediante el Storage
/// Access Framework, la vía que Android admite sin permisos especiales.
class SafDocumentRepository implements DocumentRepository {
  SafDocumentRepository({
    required this._codec,
    required this._preferences,
    SafUtil? safUtil,
    SafStream? safStream,
  }) : _safUtil = safUtil ?? SafUtil(),
       _safStream = safStream ?? SafStream();

  static const _folderUriKey = 'folder_uri';
  static const _folderNameKey = 'folder_name';

  /// Hace que el selector se abra directamente en Documents.
  static const _documentsUri =
      'content://com.android.externalstorage.documents/document/primary%3ADocuments';

  final DocumentCodec _codec;
  final SharedPreferencesAsync _preferences;
  final SafUtil _safUtil;
  final SafStream _safStream;

  @override
  Future<DocumentFolder?> currentFolder() =>
      _guard('No se pudo acceder a la carpeta.', () async {
        final uri = await _preferences.getString(_folderUriKey);
        if (uri == null) return null;
        final accessible =
            await _safUtil.hasPersistedPermission(uri, checkWrite: true) &&
            await _safUtil.exists(uri, true);
        if (!accessible) return null;
        return DocumentFolder(
          uri: uri,
          name: await _preferences.getString(_folderNameKey) ?? '',
        );
      });

  @override
  Future<DocumentFolder?> chooseFolder() =>
      _guard('No se pudo usar esa carpeta.', () async {
        final picked = await _safUtil.pickDirectory(
          initialUri: _documentsUri,
          writePermission: true,
          persistablePermission: true,
        );
        if (picked == null) return null;
        await _preferences.setString(_folderUriKey, picked.uri);
        await _preferences.setString(_folderNameKey, picked.name);
        return DocumentFolder(uri: picked.uri, name: picked.name);
      });

  @override
  Future<List<DocumentRef>> list() =>
      _guard('No se pudieron leer los documentos.', () async {
        final folder = await _requireFolder();
        final files = await _safUtil.list(folder.uri);
        return files.where(_isDocument).map(_toRef).toList()
          ..sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
      });

  @override
  Future<DocumentContent> read(DocumentRef document) => _guard(
    'No se pudo abrir "${document.name}".',
    () async => _codec.decode(await _safStream.readFileBytes(document.uri)),
  );

  @override
  Future<DocumentRef> create(String name, String text) =>
      _guard('No se pudo guardar el documento.', () async {
        final validName = normalizeName(name);
        _requireFreeName(validName, await list());
        return _writeNew(validName, _codec.encode(text));
      });

  @override
  Future<void> overwrite(DocumentRef document, String text) => _guard(
    'No se pudo guardar "${document.name}".',
    () => _safStream.writeFileUriBytes(document.uri, _codec.encode(text)),
  );

  @override
  Future<DocumentRef> rename(DocumentRef document, String newName) => _guard(
    'No se pudo renombrar "${document.name}".',
    () async {
      final validName = normalizeName(newName);
      if (validName == document.name) return document;
      final others = (await list()).where((it) => it.uri != document.uri);
      _requireFreeName(validName, others);

      var uri = document.uri;
      if (validName.toLowerCase() == document.name.toLowerCase()) {
        // Android no distingue mayúsculas: creería que el nombre está ocupado
        // por el propio archivo y añadiría "(1)". Se evita con un paso previo.
        final suffix = DateTime.now().millisecondsSinceEpoch;
        uri = (await _renameFile(uri, '$validName $suffix')).uri;
      }
      return _toRef(await _renameFile(uri, validName));
    },
  );

  @override
  Future<DeletedDocument> delete(DocumentRef document) =>
      _guard('No se pudo eliminar "${document.name}".', () async {
        final bytes = await _safStream.readFileBytes(document.uri);
        await _safUtil.delete(document.uri, false);
        return DeletedDocument(name: document.name, bytes: bytes);
      });

  @override
  Future<DocumentRef> restore(DeletedDocument document) => _guard(
    'No se pudo recuperar "${document.name}".',
    () => _writeNew(document.name, document.bytes),
  );

  Future<SafDocumentFile> _renameFile(String uri, String name) =>
      _safUtil.rename(uri, false, '$name${_codec.extension}');

  Future<DocumentRef> _writeNew(String name, Uint8List bytes) async {
    final folder = await _requireFolder();
    final file = await _safStream.writeFileBytes(
      folder.uri,
      '$name${_codec.extension}',
      _codec.mimeType,
      bytes,
    );
    return DocumentRef(
      uri: file.uri.toString(),
      // Android puede ajustar el nombre si coincide con otro archivo.
      name: _withoutExtension(file.fileName ?? name),
      modifiedAt: DateTime.now(),
    );
  }

  void _requireFreeName(String name, Iterable<DocumentRef> documents) {
    final taken = documents.any(
      (document) => document.name.toLowerCase() == name.toLowerCase(),
    );
    if (taken) throw DuplicateNameFailure(name);
  }

  Future<DocumentFolder> _requireFolder() async {
    final folder = await currentFolder();
    if (folder == null) {
      throw const StorageFailure(
        'No hay acceso a la carpeta. Vuelve a elegirla.',
      );
    }
    return folder;
  }

  bool _isDocument(SafDocumentFile file) =>
      !file.isDir &&
      file.name.toLowerCase().endsWith(_codec.extension) &&
      // Archivos temporales de Word y ocultos.
      !file.name.startsWith('~') &&
      !file.name.startsWith('.');

  DocumentRef _toRef(SafDocumentFile file) => DocumentRef(
    uri: file.uri,
    name: _withoutExtension(file.name),
    modifiedAt: DateTime.fromMillisecondsSinceEpoch(file.lastModified),
  );

  String _withoutExtension(String fileName) =>
      fileName.toLowerCase().endsWith(_codec.extension)
      ? fileName.substring(0, fileName.length - _codec.extension.length)
      : fileName;

  /// Traduce los errores de los plugins; los del dominio pasan sin cambios.
  Future<T> _guard<T>(String message, Future<T> Function() action) async {
    try {
      return await action();
    } on DocumentFailure {
      rethrow;
    } on PlatformException catch (error) {
      throw StorageFailure('$message ${error.message ?? ''}'.trim());
    } on Exception {
      throw StorageFailure(message);
    }
  }
}
