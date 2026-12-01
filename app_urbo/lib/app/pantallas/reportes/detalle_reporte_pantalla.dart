import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/formato_fecha.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../../core/widgets/estados.dart';
import '../../../core/widgets/mapa_ubicacion.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';

/// Detalle de un reporte con su avance (boceto 09).
///
/// Se actualiza en tiempo real: si el comité cambia el estado, se ve al instante.
class DetalleReportePantalla extends StatefulWidget {
  const DetalleReportePantalla({super.key, required this.reporteId});

  final String reporteId;

  @override
  State<DetalleReportePantalla> createState() => _DetalleReportePantallaState();
}

class _DetalleReportePantallaState extends State<DetalleReportePantalla> {
  late final _reporte = ReportesServicio.instancia.reporte(widget.reporteId);
  bool _eliminando = false;

  /// Pide confirmación (boceto 10) y elimina el reporte.
  Future<void> _eliminar() async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar este reporte?',
      mensaje: 'Esta acción no se puede deshacer. El reporte dejará de verse en la lista de tu colonia.',
      textoConfirmar: 'Eliminar',
    );
    if (!confirmado || !mounted) return;
    setState(() => _eliminando = true);
    try {
      final confirmadoServidor = await ReportesServicio.instancia.eliminar(widget.reporteId);
      mostrarMensaje(
        confirmadoServidor
            ? 'Reporte eliminado.'
            : 'Conexión lenta o sin internet: el reporte se eliminará automáticamente.',
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _eliminando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Reporte?>(
      stream: _reporte,
      builder: (context, s) {
        final reporte = s.data;
        final esMio = reporte != null && reporte.autorId == Sesion.instancia.usuario?.uid;

        final Widget cuerpo;
        if (s.hasError) {
          cuerpo = EstadoVacio(
            icono: Icons.wifi_off_rounded,
            titulo: 'No se pudo cargar el reporte',
            mensaje: mensajeDeError(s.error!),
          );
        } else if (reporte == null && (_eliminando || s.connectionState == ConnectionState.waiting)) {
          // Al eliminarlo, el stream avisa que ya no existe antes de cerrar la pantalla.
          cuerpo = const Cargando();
        } else if (reporte == null) {
          cuerpo = const EstadoVacio(
            icono: Icons.search_off_rounded,
            titulo: 'Este reporte ya no existe',
            mensaje: 'Pudo haber sido eliminado por su autor o por el comité.',
          );
        } else {
          cuerpo = _Contenido(reporte: reporte, esMio: esMio);
        }

        return PantallaHoja(
          titulo: 'Detalle del reporte',
          pie: esMio
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Solo tú puedes eliminar este reporte porque tú lo creaste.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: UrboColores.textoTenue),
                    ),
                    const SizedBox(height: 10),
                    BotonUrbo(
                      texto: 'Eliminar mi reporte',
                      icono: Icons.delete_outline_rounded,
                      tipo: TipoBoton.peligro,
                      cargando: _eliminando,
                      alPresionar: _eliminar,
                    ),
                  ],
                )
              : null,
          cuerpo: cuerpo,
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.reporte, required this.esMio});

  final Reporte reporte;
  final bool esMio;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        // Encabezado: categoría, título y estado.
        Row(
          children: [
            IconoCategoria(categoria: reporte.categoria, tamano: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reporte.titulo, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      EtiquetaEstado(estado: reporte.estado),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          reporte.nombreCategoria,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: UrboColores.textoSecundario,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        // Mapa con el punto exacto (los reportes antiguos no lo tienen).
        if (reporte.ubicacion case final punto?) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 190, child: MapaUbicacion(punto: punto, interactivo: false)),
          ),
          const SizedBox(height: 12),
        ],
        // Datos del reporte.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: UrboColores.borde),
          ),
          child: Column(
            children: [
              _Dato(icono: Icons.location_on_outlined, etiqueta: 'Dirección', valor: reporte.direccion),
              const Divider(),
              if (reporte.descripcion.isNotEmpty) ...[
                _Dato(icono: Icons.notes_rounded, etiqueta: 'Descripción del problema', valor: reporte.descripcion),
                const Divider(),
              ],
              _Dato(
                icono: Icons.calendar_today_outlined,
                etiqueta: 'Fecha del reporte',
                valor: FormatoFecha.fechaHora(reporte.fechaCreacion),
              ),
              const Divider(),
              _Dato(
                icono: Icons.person_outline_rounded,
                etiqueta: 'Reportó',
                valor: esMio ? '${reporte.autorNombre} (tú)' : reporte.autorNombre,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text('Avance del reporte', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        LineaAvance(reporte: reporte, esMio: esMio),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.etiqueta, required this.valor});

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: UrboColores.textoSecundario),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: const TextStyle(fontSize: 12, color: UrboColores.textoSecundario)),
                const SizedBox(height: 3),
                Text(valor, style: const TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Línea vertical con los tres pasos: Pendiente → En proceso → Resuelto.
class LineaAvance extends StatelessWidget {
  const LineaAvance({super.key, required this.reporte, required this.esMio});

  final Reporte reporte;
  final bool esMio;

  @override
  Widget build(BuildContext context) {
    final actual = reporte.estado.index;
    final pasos = EstadoReporte.values;
    return Column(
      children: [
        for (var i = 0; i < pasos.length; i++)
          _Paso(
            estado: pasos[i],
            // Un paso está "hecho" si ya se pasó, o si es el último y está resuelto.
            hecho: i < actual || (i == actual && reporte.estado == EstadoReporte.resuelto),
            esActual: i == actual,
            esUltimo: i == pasos.length - 1,
            // La línea hacia el siguiente paso es sólida si ese paso ya se alcanzó.
            siguienteAlcanzado: i + 1 <= actual,
            descripcion: _descripcion(pasos[i], i <= actual),
            fecha: _fecha(pasos[i]),
          ),
      ],
    );
  }

  String _descripcion(EstadoReporte estado, bool alcanzado) => switch (estado) {
    EstadoReporte.pendiente => esMio ? 'El comité recibió tu reporte' : 'El comité recibió el reporte',
    EstadoReporte.enProceso => 'El comité está atendiendo el problema',
    EstadoReporte.resuelto =>
      alcanzado
          ? 'El problema quedó solucionado'
          : (esMio ? 'Te enviaremos una notificación' : 'Pendiente de solución'),
  };

  DateTime? _fecha(EstadoReporte estado) => switch (estado) {
    EstadoReporte.pendiente => reporte.fechaCreacion,
    EstadoReporte.enProceso => reporte.fechaEnProceso,
    EstadoReporte.resuelto => reporte.fechaResuelto,
  };
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.estado,
    required this.hecho,
    required this.esActual,
    required this.esUltimo,
    required this.siguienteAlcanzado,
    required this.descripcion,
    required this.fecha,
  });

  final EstadoReporte estado;
  final bool hecho;
  final bool esActual;
  final bool esUltimo;
  final bool siguienteAlcanzado;
  final String descripcion;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final futuro = !hecho && !esActual;
    final Widget circulo;
    if (hecho) {
      circulo = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(color: UrboColores.negro, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
      );
    } else if (esActual) {
      circulo = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: UrboColores.negro, width: 3),
        ),
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(color: UrboColores.negro, shape: BoxShape.circle),
        ),
      );
    } else {
      circulo = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: UrboColores.lineaFutura, width: 2),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                circulo,
                if (!esUltimo)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: CustomPaint(
                        size: const Size(3, double.infinity),
                        painter: _Conector(solido: siguienteAlcanzado),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: esUltimo ? 0 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        estado.nombre,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: futuro ? FontWeight.w600 : FontWeight.w700,
                          color: futuro ? UrboColores.textoTenue : UrboColores.negro,
                        ),
                      ),
                      if (esActual)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: UrboColores.suaveDeEstado(estado),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Estado actual',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: UrboColores.textoDeEstado(estado),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    fecha != null && !futuro ? '$descripcion · ${FormatoFecha.fecha(fecha!)}' : descripcion,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: futuro ? UrboColores.textoTenue : UrboColores.textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Línea vertical entre pasos: sólida (alcanzado) o punteada (pendiente).
class _Conector extends CustomPainter {
  const _Conector({required this.solido});

  final bool solido;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final pincel = Paint()
      ..color = solido ? UrboColores.negro : UrboColores.lineaFutura
      ..strokeWidth = solido ? 3 : 2;
    if (solido) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pincel);
      return;
    }
    for (var y = 0.0; y < size.height; y += 8) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 4, size.height)), pincel);
    }
  }

  @override
  bool shouldRepaint(_Conector anterior) => anterior.solido != solido;
}
