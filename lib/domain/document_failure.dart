/// Errores previstos, con un mensaje listo para mostrar.
sealed class DocumentFailure implements Exception {
  const DocumentFailure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class InvalidNameFailure extends DocumentFailure {
  const InvalidNameFailure(super.message);
}

class DuplicateNameFailure extends DocumentFailure {
  const DuplicateNameFailure(String name)
    : super('Ya existe un documento llamado "$name".');
}

class UnreadableDocumentFailure extends DocumentFailure {
  const UnreadableDocumentFailure()
    : super('El archivo está dañado o no es un documento de Word válido.');
}

class StorageFailure extends DocumentFailure {
  const StorageFailure(super.message);
}
