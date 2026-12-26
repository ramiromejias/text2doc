import 'dart:typed_data';

/// Documento guardado en la carpeta de trabajo del móvil.
class DocumentRef {
  const DocumentRef({
    required this.uri,
    required this.name,
    required this.modifiedAt,
  });

  /// Identificador opaco que asigna el almacenamiento.
  final String uri;

  /// Nombre visible, sin extensión.
  final String name;
  final DateTime modifiedAt;
}

class DocumentContent {
  const DocumentContent({required this.text, required this.editedElsewhere});

  final String text;

  /// `true` si el archivo lo escribió otro programa (Word, por ejemplo) y, por
  /// tanto, puede tener formato que se perdería al guardar texto simple.
  final bool editedElsewhere;
}

/// Copia íntegra de un documento eliminado, para poder deshacer.
class DeletedDocument {
  const DeletedDocument({required this.name, required this.bytes});

  final String name;

  /// Archivo original, no solo el texto: así se conserva el formato de Word.
  final Uint8List bytes;
}

/// Carpeta del móvil donde se guardan los documentos.
class DocumentFolder {
  const DocumentFolder({required this.uri, required this.name});

  final String uri;
  final String name;
}
