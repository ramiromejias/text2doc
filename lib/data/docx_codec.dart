import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../domain/document.dart';
import '../domain/document_codec.dart';
import '../domain/document_failure.dart';

/// Lee y escribe `.docx` (Office Open XML) como texto simple.
class DocxCodec implements DocumentCodec {
  const DocxCodec();

  static const _appName = 'Text2Doc';
  static const _documentPath = 'word/document.xml';
  static const _appPropertiesPath = 'docProps/app.xml';

  static const _wordNs =
      'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
  static const _packageRelsNs =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  static const _officeRelsNs =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const _contentTypesNs =
      'http://schemas.openxmlformats.org/package/2006/content-types';
  static const _extendedPropertiesNs =
      'http://schemas.openxmlformats.org/officeDocument/2006/extended-properties';

  /// Propiedades con etiquetas que no son contenido (`w:tab` dentro de
  /// `w:pPr` define un tope de tabulación) y copias alternativas para
  /// versiones antiguas de Word, que duplicarían el texto.
  static const _skippedElements = {'pPr', 'rPr', 'sectPr', 'tblPr', 'Fallback'};

  @override
  String get extension => '.docx';

  @override
  String get mimeType =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

  @override
  Uint8List encode(String text) {
    final archive = Archive();
    _parts(text).forEach((path, xml) {
      archive.addFile(ArchiveFile.bytes(path, utf8.encode(xml)));
    });
    return ZipEncoder().encodeBytes(archive);
  }

  @override
  DocumentContent decode(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final document = _readPart(archive, _documentPath);
      if (document == null) throw const UnreadableDocumentFailure();
      return DocumentContent(
        text: _extractText(document),
        editedElsewhere: !_wasWrittenByThisApp(archive),
      );
    } on DocumentFailure {
      rethrow;
    } catch (_) {
      // Un archivo ajeno puede fallar de muchas formas: ZIP, UTF-8 o XML.
      throw const UnreadableDocumentFailure();
    }
  }

  XmlDocument? _readPart(Archive archive, String path) {
    final bytes = archive.findFile(path)?.readBytes();
    return bytes == null ? null : XmlDocument.parse(utf8.decode(bytes));
  }

  /// Word y los demás editores reemplazan `Application` al guardar.
  bool _wasWrittenByThisApp(Archive archive) {
    final application = _readPart(archive, _appPropertiesPath)
        ?.rootElement
        .childElements
        .where((element) => element.name.local == 'Application')
        .firstOrNull;
    return application?.innerText == _appName;
  }

  String _extractText(XmlDocument document) {
    final body = document.rootElement.childElements
        .where((element) => element.name.local == 'body')
        .firstOrNull;
    if (body == null) throw const UnreadableDocumentFailure();

    final buffer = StringBuffer();
    _writeText(body, buffer);
    final text = buffer.toString();
    // Cada párrafo añade un salto; el último no separa nada.
    return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
  }

  void _writeText(XmlElement parent, StringBuffer buffer) {
    for (final element in parent.childElements) {
      final name = element.name.local;
      if (_skippedElements.contains(name)) continue;
      switch (name) {
        case 't':
          buffer.write(element.innerText);
        case 'tab':
          buffer.write('\t');
        case 'br' || 'cr':
          buffer.write('\n');
        case 'noBreakHyphen':
          buffer.write('-');
        case 'p':
          _writeText(element, buffer);
          buffer.write('\n');
        default:
          _writeText(element, buffer);
      }
    }
  }

  Map<String, String> _parts(String text) => {
    '[Content_Types].xml': _xml('Types', _contentTypesNs, (builder) {
      void type(String element, String key, String value, String contentType) =>
          builder.element(
            element,
            attributes: {key: value, 'ContentType': contentType},
          );
      const wordMl =
          'application/vnd.openxmlformats-officedocument.wordprocessingml';
      type(
        'Default',
        'Extension',
        'rels',
        'application/vnd.openxmlformats-package.relationships+xml',
      );
      type('Default', 'Extension', 'xml', 'application/xml');
      type(
        'Override',
        'PartName',
        '/$_documentPath',
        '$wordMl.document.main+xml',
      );
      type('Override', 'PartName', '/word/styles.xml', '$wordMl.styles+xml');
      type(
        'Override',
        'PartName',
        '/$_appPropertiesPath',
        'application/vnd.openxmlformats-officedocument.extended-properties+xml',
      );
    }),
    '_rels/.rels': _relationships({
      'officeDocument': _documentPath,
      'extended-properties': _appPropertiesPath,
    }),
    'word/_rels/document.xml.rels': _relationships({'styles': 'styles.xml'}),
    _appPropertiesPath: _xml('Properties', _extendedPropertiesNs, (builder) {
      builder.element('Application', nest: _appName);
    }),
    'word/styles.xml': _stylesXml,
    _documentPath: _documentXml(text),
  };

  String _xml(
    String root,
    String namespace,
    void Function(XmlBuilder builder) nest,
  ) {
    final builder = XmlBuilder()
      ..processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    builder.element(
      root,
      attributes: {'xmlns': namespace},
      nest: () => nest(builder),
    );
    return builder.buildDocument().toXmlString();
  }

  String _relationships(Map<String, String> targets) =>
      _xml('Relationships', _packageRelsNs, (builder) {
        var id = 0;
        targets.forEach((type, target) {
          builder.element(
            'Relationship',
            attributes: {
              'Id': 'rId${++id}',
              'Type': '$_officeRelsNs/$type',
              'Target': target,
            },
          );
        });
      });

  /// Sin espacio entre párrafos, para que los saltos de línea se vean igual
  /// que en el mensaje original.
  static const _stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:styles xmlns:w="$_wordNs"><w:docDefaults>'
      '<w:rPrDefault><w:rPr>'
      '<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>'
      '<w:sz w:val="22"/><w:szCs w:val="22"/>'
      '</w:rPr></w:rPrDefault>'
      '<w:pPrDefault><w:pPr><w:spacing w:after="0"/></w:pPr></w:pPrDefault>'
      '</w:docDefaults>'
      '<w:style w:type="paragraph" w:default="1" w:styleId="Normal">'
      '<w:name w:val="Normal"/><w:qFormat/></w:style>'
      '</w:styles>';

  String _documentXml(String text) {
    final builder = XmlBuilder()
      ..processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    builder.element(
      'w:document',
      attributes: {'xmlns:w': _wordNs},
      nest: () => builder.element(
        'w:body',
        nest: () {
          for (final line in _sanitize(text).split('\n')) {
            _writeParagraph(builder, line);
          }
        },
      ),
    );
    return builder.buildDocument().toXmlString();
  }

  void _writeParagraph(XmlBuilder builder, String line) {
    builder.element(
      'w:p',
      nest: () {
        if (line.isEmpty) return;
        builder.element(
          'w:r',
          nest: () {
            final segments = line.split('\t');
            for (var i = 0; i < segments.length; i++) {
              if (i > 0) builder.element('w:tab');
              if (segments[i].isEmpty) continue;
              builder.element(
                'w:t',
                attributes: {'xml:space': 'preserve'},
                nest: segments[i],
              );
            }
          },
        );
      },
    );
  }

  /// Unifica los saltos de línea y descarta caracteres que XML 1.0 prohíbe:
  /// con uno solo, Word daría el archivo por dañado.
  String _sanitize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.replaceAll(RegExp(r'\r\n?'), '\n').runes) {
      final allowed =
          rune == 0x9 ||
          rune == 0xA ||
          (rune >= 0x20 && rune <= 0xD7FF) ||
          (rune >= 0xE000 && rune <= 0xFFFD) ||
          rune >= 0x10000;
      if (allowed) buffer.writeCharCode(rune);
    }
    return buffer.toString();
  }
}
