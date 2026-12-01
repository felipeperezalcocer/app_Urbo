import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Descarga un archivo en el navegador (como al dar clic en un enlace de descarga).
///
/// Solo funciona en web; el panel es exclusivamente web.
void descargarArchivo(Uint8List bytes, {required String nombre, String tipo = 'application/pdf'}) {
  final blob = web.Blob(<JSAny>[bytes.toJS].toJS, web.BlobPropertyBag(type: tipo));
  final url = web.URL.createObjectURL(blob);
  final enlace = web.HTMLAnchorElement()
    ..href = url
    ..download = nombre;
  web.document.body!.append(enlace);
  enlace.click();
  enlace.remove();
  web.URL.revokeObjectURL(url);
}

/// Abre [url] en una pestaña nueva (ej. el punto del reporte en Google Maps).
void abrirEnlace(String url) => web.window.open(url, '_blank');
