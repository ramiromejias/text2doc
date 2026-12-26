import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:text2doc/domain/document.dart';
import 'package:text2doc/presentation/app.dart';

import '../support/fake_document_repository.dart';

const _message = 'Hola 👋\n\n¿Nos vemos mañana?';

void main() {
  late FakeDocumentRepository repository;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(Text2DocApp(repository: repository));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Finder editor() => find.byType(TextField);

  setUp(() => repository = FakeDocumentRepository());

  testWidgets('pega, guarda como Documento1 y reabre', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': _message} : null,
    );
    await pumpApp(tester);
    await tap(tester, 'Nuevo');
    await tester.tap(find.byTooltip('Pegar'));
    await tester.pumpAndSettle();
    expect(repository.writes, 0, reason: 'no hay guardado automático');

    await tap(tester, 'Guardar');
    expect(find.text('Documento1'), findsOneWidget);
    await tap(tester, 'Guardar');
    expect(repository.contents['Documento1']!.text, _message);

    await goBack(tester);
    await tap(tester, 'Documento1');
    expect(tester.widget<TextField>(editor()).controller!.text, _message);
  });

  testWidgets('pide la carpeta si aún no hay', (tester) async {
    repository.folder = null;
    await pumpApp(tester);
    expect(find.text('Nuevo'), findsNothing);
    await tap(tester, 'Elegir carpeta');
    expect(find.text('Nuevo'), findsOneWidget);
  });

  testWidgets('un nombre repetido no cierra el diálogo', (tester) async {
    repository.contents['Carta'] = const DocumentContent(
      text: 'original',
      editedElsewhere: false,
    );
    await pumpApp(tester);
    await tap(tester, 'Nuevo');
    await tester.enterText(editor(), 'otro');
    await tester.pump();
    await tap(tester, 'Guardar');
    await tester.enterText(editor().last, 'Carta');
    await tap(tester, 'Guardar');
    expect(find.textContaining('Ya existe'), findsOneWidget);
    expect(repository.contents['Carta']!.text, 'original');
  });

  group('desde el listado', () {
    Future<void> choose(WidgetTester tester, String option) async {
      for (final name in ['Carta', 'Lista']) {
        repository.contents[name] = DocumentContent(
          text: 'texto de $name',
          editedElsewhere: false,
        );
      }
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Opciones de Carta'));
      await tester.pumpAndSettle();
      await tap(tester, option);
    }

    testWidgets('renombra sin cambiar el contenido', (tester) async {
      await choose(tester, 'Renombrar');
      expect(tester.widget<TextField>(editor()).controller!.text, 'Carta');
      await tester.enterText(editor(), 'Carta final');
      await tap(tester, 'Renombrar');
      expect(find.text('Carta final'), findsOneWidget);
      expect(find.text('Carta'), findsNothing);
      expect(repository.contents['Carta final']!.text, 'texto de Carta');
    });

    testWidgets('no renombra a un nombre ocupado', (tester) async {
      await choose(tester, 'Renombrar');
      await tester.enterText(editor(), 'Lista');
      await tap(tester, 'Renombrar');
      expect(find.textContaining('Ya existe'), findsOneWidget);
      expect(repository.contents['Lista']!.text, 'texto de Lista');
    });

    testWidgets('busca por nombre y vuelve al listado', (tester) async {
      await choose(tester, 'Renombrar');
      await tap(tester, 'Cancelar');
      await tester.tap(find.byTooltip('Buscar'));
      await tester.pumpAndSettle();
      await tester.enterText(editor(), 'lis');
      await tester.pumpAndSettle();
      expect(find.text('Lista'), findsOneWidget);
      expect(find.text('Carta'), findsNothing);

      await goBack(tester);
      expect(find.text('Carta'), findsOneWidget);
      expect(find.text('Documentos'), findsOneWidget);
    });

    testWidgets('elimina solo el documento elegido', (tester) async {
      await choose(tester, 'Eliminar');
      expect(find.text('Carta'), findsNothing);
      expect(repository.contents.keys, ['Lista']);
    });

    testWidgets('el aviso de Deshacer desaparece solo', (tester) async {
      await choose(tester, 'Eliminar');
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text('Deshacer'), findsNothing);
    });

    testWidgets('Deshacer recupera el documento', (tester) async {
      await choose(tester, 'Eliminar');
      await tap(tester, 'Deshacer');
      expect(find.text('Carta'), findsOneWidget);
      expect(repository.contents['Carta']!.text, 'texto de Carta');
    });
  });

  group('al salir con cambios', () {
    Future<void> openWithChanges(WidgetTester tester) async {
      repository.contents['Carta'] = const DocumentContent(
        text: 'original',
        editedElsewhere: false,
      );
      await pumpApp(tester);
      await tap(tester, 'Carta');
      await tester.enterText(editor(), 'cambiado');
      await tester.pump();
      await goBack(tester);
    }

    testWidgets('Cancelar sigue en el editor', (tester) async {
      await openWithChanges(tester);
      await tap(tester, 'Cancelar');
      expect(find.text('cambiado'), findsOneWidget);
      expect(repository.writes, 0);
    });

    testWidgets('Descartar sale sin guardar', (tester) async {
      await openWithChanges(tester);
      await tap(tester, 'Descartar');
      expect(find.text('Documentos'), findsOneWidget);
      expect(repository.contents['Carta']!.text, 'original');
    });

    testWidgets('Guardar guarda y sale', (tester) async {
      await openWithChanges(tester);
      await tap(tester, 'Guardar');
      expect(find.text('Documentos'), findsOneWidget);
      expect(repository.contents['Carta']!.text, 'cambiado');
    });
  });

  group('documento editado en Word', () {
    Future<void> saveChanges(WidgetTester tester) async {
      repository.contents['Informe'] = const DocumentContent(
        text: 'con formato',
        editedElsewhere: true,
      );
      await pumpApp(tester);
      await tap(tester, 'Informe');
      await tester.enterText(editor(), 'nuevo');
      await tester.pump();
      await tap(tester, 'Guardar');
      expect(find.text('Se perdería el formato'), findsOneWidget);
    }

    testWidgets('Cancelar no toca el archivo', (tester) async {
      await saveChanges(tester);
      await tap(tester, 'Cancelar');
      expect(repository.writes, 0);
    });

    testWidgets('Guardar copia conserva el original', (tester) async {
      await saveChanges(tester);
      await tap(tester, 'Guardar copia');
      await tap(tester, 'Guardar');
      expect(repository.contents['Informe']!.text, 'con formato');
      expect(repository.contents['Documento1']!.text, 'nuevo');
    });

    testWidgets('Sobrescribir reemplaza el archivo', (tester) async {
      await saveChanges(tester);
      await tap(tester, 'Sobrescribir');
      expect(repository.contents['Informe']!.text, 'nuevo');
    });
  });
}
