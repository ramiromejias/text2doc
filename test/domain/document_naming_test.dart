import 'package:flutter_test/flutter_test.dart';
import 'package:text2doc/domain/document_failure.dart';
import 'package:text2doc/domain/document_naming.dart';

void main() {
  group('nextDefaultName', () {
    test('empieza en Documento1', () {
      expect(nextDefaultName(const []), 'Documento1');
    });

    test('usa el primer número libre', () {
      expect(nextDefaultName(['Documento1', 'Documento3']), 'Documento2');
    });

    test('ignora mayúsculas y nombres ajenos', () {
      expect(nextDefaultName(['documento1', 'Carta']), 'Documento2');
    });
  });

  group('normalizeName', () {
    test('quita espacios y extensión', () {
      expect(normalizeName('  Carta año.DOCX '), 'Carta año');
    });

    for (final name in ['', '   ', '.docx', 'a/b', 'a:b', '.oculto', 'fin.']) {
      test('rechaza "$name"', () {
        expect(() => normalizeName(name), throwsA(isA<InvalidNameFailure>()));
      });
    }
  });
}
