<p align="center">
  <img src="assets/logo.png" width="120" alt="Logo de Text2Doc">
</p>

<h1 align="center">Text2Doc</h1>

<p align="center">
  App Android para convertir un texto copiado en un documento de Word.
</p>

Te llega un texto largo por WhatsApp y quieres darle formato e imprimirlo desde
la PC. Con Text2Doc lo pegas en un documento nuevo y lo guardas como `.docx` en
el móvil. Después conectas el móvil a la PC por USB y abres el archivo en Word.

<p align="center">
  <img src="docs/capturas/lista.png" width="250" alt="Lista de documentos guardados">
  <img src="docs/capturas/editor.png" width="250" alt="Editor con un texto pegado">
  <img src="docs/capturas/guardar.png" width="250" alt="Diálogo para elegir nombre y carpeta">
</p>

## Funciones

- **Pegar y guardar:** crea archivos `.docx` reales en la carpeta que elijas,
  por ejemplo Documents.
- **Nombre propuesto:** sugiere el primero libre de Documento1, Documento2, etc.
- **Editar:** abre los `.docx` de la carpeta y edita su texto.
- **Organizar:** busca por nombre sin distinguir mayúsculas ni tildes, renombra
  y elimina con opción de deshacer.
- **Proteger el formato:** si el documento se guardó con otro programa, como
  Word, avisa antes de sobrescribirlo y permite guardar una copia.
- **Todo en el móvil:** no usa cuentas ni servidores, y no pide permiso de
  Internet.

## Uso

1. La primera vez, elige la carpeta donde se guardarán los documentos.
2. Copia el texto en WhatsApp o en cualquier otra app.
3. En Text2Doc, toca **Nuevo** y después el icono de pegar.
4. Toca **Guardar** y confirma el nombre.
5. Conecta el móvil a la PC por USB en modo de transferencia de archivos y abre
   el documento desde la carpeta elegida.

## Limitaciones

- Solo maneja texto simple. El formato, las imágenes y las tablas se añaden en
  Word.
- No hay guardado automático. Si sales con cambios pendientes, la app pregunta
  si quieres guardarlos.
- Solo está disponible para Android y en español.

## Compilar

Requisitos:

- Flutter 3.50.4, la versión con la que se desarrolla el proyecto.
- Android SDK 36 y JDK 17 o posterior.
- Un móvil con Android 7.0 (API 24) o posterior.

Desde la raíz del proyecto:

```sh
flutter pub get
flutter run
```

Para generar los APK:

```sh
flutter build apk --release --split-per-abi
```

Quedan en `build/app/outputs/flutter-apk/`. La mayoría de los móviles actuales
usa `app-arm64-v8a-release.apk`.

`gradlew` y `gradle-wrapper.jar` no están en el repositorio: Flutter los crea en
la primera compilación.

> [!NOTE]
> El APK de release se firma con la clave de depuración del equipo que lo
> compila. Android no permite actualizar la app con un APK firmado en otro
> equipo: hay que desinstalarla antes. Los documentos no se borran, pero hay que
> volver a elegir la carpeta.

## Desarrollo

```sh
flutter analyze
flutter test
```

El código se divide en tres capas:

| Carpeta | Contenido |
| --- | --- |
| `lib/domain` | Modelos, reglas de nombres, búsqueda e interfaces |
| `lib/data` | Lectura y escritura de `.docx` y acceso a la carpeta del móvil |
| `lib/presentation` | Pantallas y diálogos |

El acceso a los archivos usa el
[Storage Access Framework](https://developer.android.com/guide/topics/providers/document-provider)
de Android, así que la app solo ve la carpeta que eliges. Los `.docx` se generan
y se leen en Dart con los paquetes [`archive`](https://pub.dev/packages/archive)
y [`xml`](https://pub.dev/packages/xml).

## Licencia

Publicado con la [licencia MIT](LICENSE).
