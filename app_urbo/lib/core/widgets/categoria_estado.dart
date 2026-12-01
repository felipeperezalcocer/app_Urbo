import 'package:flutter/material.dart';

import '../modelos/reporte.dart';
import '../tema/colores.dart';
import '../tema/iconos.dart';

/// Cuadro negro redondeado con el icono blanco de la categoría.
class IconoCategoria extends StatelessWidget {
  const IconoCategoria({super.key, required this.categoria, this.tamano = 48});

  final CategoriaReporte categoria;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final icono = tamano * 0.54;
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: UrboColores.negro, borderRadius: BorderRadius.circular(tamano * 0.28)),
      alignment: Alignment.center,
      child: GlifoCategoria(categoria: categoria, tamano: icono),
    );
  }
}

/// Solo el dibujo de la categoría (sin cuadro de fondo), del [color] indicado.
/// Lo usan [IconoCategoria] y los filtros por categoría.
///
/// La imagen sale de `assets/iconos/` (ver [UrboIconos]); si falta el
/// archivo se usa el dibujo original de [_GlifoDibujado].
class GlifoCategoria extends StatelessWidget {
  const GlifoCategoria({super.key, required this.categoria, this.tamano = 24, this.color = Colors.white});

  final CategoriaReporte categoria;
  final double tamano;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IconoArchivo(
      ruta: UrboIconos.deCategoria(categoria),
      tamano: tamano,
      color: color,
      respaldo: _GlifoDibujado(categoria: categoria, tamano: tamano, color: color),
    );
  }
}

/// Dibujo original de cada categoría (respaldo si falta el PNG).
class _GlifoDibujado extends StatelessWidget {
  const _GlifoDibujado({required this.categoria, required this.tamano, required this.color});

  final CategoriaReporte categoria;
  final double tamano;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return switch (categoria) {
      CategoriaReporte.baches => CustomPaint(size: Size.square(tamano), painter: _ConoPainter(color)),
      CategoriaReporte.postes => Icon(Icons.lightbulb_outline_rounded, color: color, size: tamano),
      CategoriaReporte.agua => Icon(Icons.water_drop_outlined, color: color, size: tamano),
      CategoriaReporte.otra => Icon(Icons.more_horiz_rounded, color: color, size: tamano),
    };
  }
}

/// Dibuja el cono de tráfico del boceto (categoría Baches).
/// Material Icons no incluye un cono, y dibujarlo evita agregar paquetes.
class _ConoPainter extends CustomPainter {
  const _ConoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Coordenadas originales del boceto en una cuadrícula de 24×24.
    final k = size.width / 24;
    final pincel = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final trazo = Path()
      ..moveTo(4 * k, 20 * k)
      ..lineTo(20 * k, 20 * k)
      ..moveTo(8.5 * k, 20 * k)
      ..lineTo(11 * k, 4 * k)
      ..lineTo(13 * k, 4 * k)
      ..lineTo(15.5 * k, 20 * k)
      ..moveTo(9.6 * k, 13 * k)
      ..lineTo(14.4 * k, 13 * k)
      ..moveTo(10.4 * k, 8.5 * k)
      ..lineTo(13.6 * k, 8.5 * k);
    canvas.drawPath(trazo, pincel);
  }

  @override
  bool shouldRepaint(covariant _ConoPainter oldDelegate) => oldDelegate.color != color;
}

/// Etiqueta de color con el estado ("Pendiente", "En proceso", "Resuelto").
class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado({super.key, required this.estado});

  final EstadoReporte estado;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: UrboColores.deEstado(estado), borderRadius: BorderRadius.circular(11)),
      child: Text(
        estado.nombre,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: UrboColores.negro),
      ),
    );
  }
}
