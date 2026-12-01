import 'dart:io';
import 'dart:typed_data';

import 'package:app_urbo/core/modelos/reporte.dart';
import 'package:app_urbo/core/tema/iconos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lee ancho y alto de un PNG desde su encabezado (bloque IHDR).
(int, int) _medidasPng(Uint8List bytes) {
  final datos = ByteData.sublistView(bytes);
  return (datos.getUint32(16), datos.getUint32(20));
}

void main() {
  // Todos los iconos que la app espera encontrar en assets/iconos/.
  final rutas = [
    UrboIconos.todos,
    ...CategoriaReporte.values.map(UrboIconos.deCategoria),
    UrboIconos.inicio,
    UrboIconos.misReportes,
    UrboIconos.avisos,
    UrboIconos.perfil,
  ];

  for (final ruta in rutas) {
    test('el icono $ruta existe, es PNG y mide 192×192', () {
      final archivo = File(ruta);
      expect(archivo.existsSync(), isTrue, reason: 'Falta $ruta (debe conservar ese nombre).');
      final bytes = archivo.readAsBytesSync();
      expect(bytes.sublist(1, 4), 'PNG'.codeUnits, reason: '$ruta no es un PNG.');
      expect(_medidasPng(bytes), (192, 192), reason: '$ruta debe medir 192×192 px.');
    });
  }
}
