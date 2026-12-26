import 'package:flutter_test/flutter_test.dart';
import 'package:text2doc/domain/document.dart';
import 'package:text2doc/domain/document_search.dart';

void main() {
  final documents = [
    for (final name in ['Reunión enero', 'Año nuevo', 'Documento1'])
      DocumentRef(uri: name, name: name, modifiedAt: DateTime(2026)),
  ];
  List<String> search(String query) => [
    for (final document in searchByName(documents, query)) document.name,
  ];

  test('ignora mayúsculas y tildes', () {
    expect(search('REUNION'), ['Reunión enero']);
    expect(search('documentó'), ['Documento1']);
  });

  test('distingue la ñ de la n', () {
    expect(search('ano'), isEmpty);
    expect(search('año'), ['Año nuevo']);
  });

  test('una búsqueda vacía muestra todo', () {
    expect(search('  '), hasLength(3));
  });
}
