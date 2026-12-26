import 'document_failure.dart';

const _defaultPrefix = 'Documento';
final _forbiddenCharacters = RegExp(r'[\\/:*?"<>|\x00-\x1F]');

/// Primer nombre libre de la serie Documento1, Documento2, etc.
///
/// Ignora mayúsculas porque el almacenamiento de Android tampoco las distingue.
String nextDefaultName(Iterable<String> existingNames) {
  final taken = existingNames.map((name) => name.toLowerCase()).toSet();
  var number = 1;
  while (taken.contains('$_defaultPrefix$number'.toLowerCase())) {
    number++;
  }
  return '$_defaultPrefix$number';
}

/// Devuelve el nombre sin extensión ni espacios sobrantes.
///
/// Lanza [InvalidNameFailure] si no es válido en Android o en Windows, donde
/// se abrirá después el archivo.
String normalizeName(String input) {
  final name = input
      .trim()
      .replaceFirst(RegExp(r'\.docx$', caseSensitive: false), '')
      .trimRight();
  if (name.isEmpty) {
    throw const InvalidNameFailure('Escribe un nombre para el documento.');
  }
  if (_forbiddenCharacters.hasMatch(name)) {
    throw const InvalidNameFailure(
      r'El nombre no puede contener \ / : * ? " < > |',
    );
  }
  if (name.startsWith('.') || name.endsWith('.')) {
    throw const InvalidNameFailure(
      'El nombre no puede empezar ni terminar con un punto.',
    );
  }
  if (name.length > 100) {
    throw const InvalidNameFailure('El nombre es demasiado largo.');
  }
  return name;
}
