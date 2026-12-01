/// Funciones del navegador que usa el panel: descargar archivos y abrir enlaces.
///
/// En el navegador usa la implementación web real; en otras plataformas
/// (por ejemplo, al correr las pruebas) usa una versión que avisa que no está
/// disponible. Así el resto del panel no depende directamente de `dart:js_interop`.
library;

export 'navegador_otros.dart' if (dart.library.js_interop) 'navegador_web.dart';
