import 'dart:typed_data';

import 'document.dart';

/// Convierte entre texto simple y el formato de archivo en disco.
abstract interface class DocumentCodec {
  /// Extensión con punto, por ejemplo `.docx`.
  String get extension;
  String get mimeType;

  Uint8List encode(String text);

  /// Lanza `UnreadableDocumentFailure` si [bytes] no tiene el formato esperado.
  DocumentContent decode(Uint8List bytes);
}
