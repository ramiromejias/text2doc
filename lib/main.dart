import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/docx_codec.dart';
import 'data/saf_document_repository.dart';
import 'presentation/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    Text2DocApp(
      repository: SafDocumentRepository(
        codec: const DocxCodec(),
        preferences: SharedPreferencesAsync(),
      ),
    ),
  );
}
