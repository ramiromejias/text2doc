import 'document.dart';

/// Documentos cuyo nombre contiene [query], sin distinguir mayúsculas ni tildes.
List<DocumentRef> searchByName(List<DocumentRef> documents, String query) {
  final needle = _fold(query.trim());
  if (needle.isEmpty) return documents;
  return documents
      .where((document) => _fold(document.name).contains(needle))
      .toList();
}

String _fold(String text) {
  const accented = 'áéíóúü';
  const plain = 'aeiouu';
  var folded = text.toLowerCase();
  for (var i = 0; i < accented.length; i++) {
    folded = folded.replaceAll(accented[i], plain[i]);
  }
  return folded;
}
