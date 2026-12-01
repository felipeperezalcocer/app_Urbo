import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Logo de URBO (lo usan la app móvil y el panel web).
///
/// ► PARA CAMBIAR EL LOGO: reemplaza el archivo
///   `assets/images/logo_urbo.png` por el tuyo (mismo nombre).
///   Recomendado: PNG cuadrado de 512×512 px, de un solo color y con fondo
///   transparente. La app lo pinta del [color] indicado (blanco sobre fondos
///   oscuros), así que funciona aunque tu logo sea negro.
class UrboLogo extends StatelessWidget {
  const UrboLogo({super.key, this.tamano = 84, this.color = Colors.white});

  /// Ruta del archivo del logo dentro del proyecto.
  static const ruta = 'assets/images/logo_urbo.png';

  final double tamano;
  final Color color;

  /// Devuelve el logo pintado de blanco en PNG (para el encabezado negro del
  /// PDF), sin importar el color del archivo original. `null` si no existe.
  static Future<Uint8List?> bytesEnBlanco({int ancho = 160}) async {
    try {
      final datos = await rootBundle.load(ruta);
      final codec = await ui.instantiateImageCodec(datos.buffer.asUint8List(), targetWidth: ancho);
      final imagen = (await codec.getNextFrame()).image;
      final grabadora = ui.PictureRecorder();
      Canvas(
        grabadora,
      ).drawImage(imagen, Offset.zero, Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcIn));
      final blanca = await grabadora.endRecording().toImage(imagen.width, imagen.height);
      final png = await blanca.toByteData(format: ui.ImageByteFormat.png);
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      ruta,
      width: tamano,
      height: tamano,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      // Carga el logo al tamaño en que se dibuja (ahorra memoria).
      cacheWidth: (tamano * MediaQuery.devicePixelRatioOf(context)).round(),
      // Si el archivo no existe, se deja el espacio vacío en lugar de fallar.
      errorBuilder: (_, _, _) => SizedBox.square(dimension: tamano),
    );
  }
}
