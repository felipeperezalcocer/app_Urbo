import 'dart:typed_data';

/// Versión para plataformas sin navegador: el panel solo se usa en web.
void descargarArchivo(Uint8List bytes, {required String nombre, String tipo = 'application/pdf'}) {
  throw UnsupportedError('La descarga de archivos solo está disponible en el panel web.');
}

/// Versión para plataformas sin navegador.
void abrirEnlace(String url) {
  throw UnsupportedError('Abrir enlaces solo está disponible en el panel web.');
}
