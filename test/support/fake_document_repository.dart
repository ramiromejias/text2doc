import 'dart:convert';

import 'package:text2doc/domain/document.dart';
import 'package:text2doc/domain/document_failure.dart';
import 'package:text2doc/domain/document_naming.dart';
import 'package:text2doc/domain/document_repository.dart';

/// Repositorio en memoria con las mismas reglas que el real.
class FakeDocumentRepository implements DocumentRepository {
  FakeDocumentRepository({this.folder = documents});

  static const documents = DocumentFolder(uri: 'documents', name: 'Documents');

  DocumentFolder? folder;
  final Map<String, DocumentContent> contents = {};
  int writes = 0;

  @override
  Future<DocumentFolder?> currentFolder() async => folder;

  @override
  Future<DocumentFolder?> chooseFolder() async => folder = documents;

  @override
  Future<List<DocumentRef>> list() async => contents.keys.map(_ref).toList();

  @override
  Future<DocumentContent> read(DocumentRef document) async =>
      contents[document.name]!;

  @override
  Future<DocumentRef> create(String name, String text) async {
    final validName = normalizeName(name);
    if (contents.containsKey(validName)) throw DuplicateNameFailure(validName);
    _write(validName, text);
    return _ref(validName);
  }

  @override
  Future<void> overwrite(DocumentRef document, String text) async =>
      _write(document.name, text);

  @override
  Future<DocumentRef> rename(DocumentRef document, String newName) async {
    final validName = normalizeName(newName);
    if (validName == document.name) return document;
    if (contents.containsKey(validName)) throw DuplicateNameFailure(validName);
    contents[validName] = contents.remove(document.name)!;
    return _ref(validName);
  }

  @override
  Future<DeletedDocument> delete(DocumentRef document) async {
    final text = contents.remove(document.name)!.text;
    return DeletedDocument(name: document.name, bytes: utf8.encode(text));
  }

  @override
  Future<DocumentRef> restore(DeletedDocument document) async {
    _write(document.name, utf8.decode(document.bytes));
    return _ref(document.name);
  }

  void _write(String name, String text) {
    writes++;
    contents[name] = DocumentContent(text: text, editedElsewhere: false);
  }

  DocumentRef _ref(String name) =>
      DocumentRef(uri: name, name: name, modifiedAt: DateTime(2026, 12, 25));
}
