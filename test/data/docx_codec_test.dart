import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text2doc/data/docx_codec.dart';
import 'package:text2doc/domain/document_failure.dart';

const _codec = DocxCodec();

String _roundTrip(String text) => _codec.decode(_codec.encode(text)).text;

/// `.docx` mínimo como el que dejaría otro programa.
Uint8List _foreignDocx(String body) {
  const ns = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(
        'word/document.xml',
        utf8.encode(
          '<w:document xmlns:w="$ns"><w:body>$body</w:body></w:document>',
        ),
      ),
    )
    ..addFile(
      ArchiveFile.bytes(
        'docProps/app.xml',
        utf8.encode(
          '<Properties><Application>Microsoft Office Word</Application></Properties>',
        ),
      ),
    );
  return ZipEncoder().encodeBytes(archive);
}

void main() {
  group('ida y vuelta', () {
    const samples = {
      'vacío': '',
      'acentos': '¿Qué tal, Íñigo? Mañana más.',
      'emojis': 'Listo 👍🏽 familia 👨‍👩‍👧 bandera 🇨🇺',
      'saltos y líneas vacías': '\nUno\n\n\nDos\n',
      'espacios y tabulaciones': '  a  b\t\tc ',
      'caracteres de XML': '<b> & "comillas" \'simples\' ]]>',
      'marcas de WhatsApp': '*negrita* _cursiva_ ~tachado~',
    };
    samples.forEach((description, text) {
      test(description, () => expect(_roundTrip(text), text));
    });

    test('unifica los saltos de línea de Windows', () {
      expect(_roundTrip('a\r\nb\rc'), 'a\nb\nc');
    });

    test('descarta caracteres que dañarían el archivo', () {
      expect(_roundTrip('a\u0000b\u000Bc\uD800d'), 'abcd');
    });
  });

  test('reconoce sus propios archivos', () {
    expect(_codec.decode(_codec.encode('hola')).editedElsewhere, isFalse);
  });

  test('extrae solo el texto de un archivo de Word', () {
    final content = _codec.decode(
      _foreignDocx(
        '<w:p><w:pPr><w:tabs><w:tab w:val="left"/></w:tabs></w:pPr>'
        '<w:r><w:rPr><w:b/></w:rPr><w:t>Hola</w:t></w:r>'
        '<w:r><w:tab/><w:t>mundo</w:t><w:br/><w:t>fin</w:t></w:r></w:p>'
        '<w:tbl><w:tr><w:tc><w:p><w:r><w:t>celda</w:t></w:r></w:p></w:tc>'
        '</w:tr></w:tbl><w:sectPr/>',
      ),
    );
    expect(content.text, 'Hola\tmundo\nfin\ncelda');
    expect(content.editedElsewhere, isTrue);
  });

  test('rechaza archivos que no son .docx', () {
    for (final bytes in [
      Uint8List(0),
      utf8.encode('texto suelto'),
      ZipEncoder().encodeBytes(Archive()),
    ]) {
      expect(
        () => _codec.decode(bytes),
        throwsA(isA<UnreadableDocumentFailure>()),
      );
    }
  });
}
