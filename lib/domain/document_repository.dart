import 'document.dart';

/// Acceso a los documentos. Las operaciones lanzan `DocumentFailure`.
abstract interface class DocumentRepository {
  /// Carpeta elegida, o `null` si falta elegirla o se perdió el permiso.
  Future<DocumentFolder?> currentFolder();

  /// Pide al usuario una carpeta. Devuelve `null` si cancela.
  Future<DocumentFolder?> chooseFolder();

  /// Documentos de la carpeta actual, del más reciente al más antiguo.
  Future<List<DocumentRef>> list();

  Future<DocumentContent> read(DocumentRef document);

  /// Crea un archivo nuevo. Nunca sobrescribe uno existente.
  Future<DocumentRef> create(String name, String text);

  Future<void> overwrite(DocumentRef document, String text);

  /// Cambia el nombre sin tocar el contenido. Nunca pisa otro documento.
  Future<DocumentRef> rename(DocumentRef document, String newName);

  /// Borra el archivo y devuelve lo necesario para [restore].
  Future<DeletedDocument> delete(DocumentRef document);

  Future<DocumentRef> restore(DeletedDocument document);
}
