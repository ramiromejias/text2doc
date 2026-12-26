import 'package:material_ui/material_ui.dart';

import '../domain/document_repository.dart';
import 'document_list_screen.dart';

class Text2DocApp extends StatelessWidget {
  const Text2DocApp({required this.repository, super.key});

  final DocumentRepository repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Text2Doc',
    // La app solo existe en español, sea cual sea el idioma del móvil.
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
    ),
    home: DocumentListScreen(repository: repository),
  );
}
