import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/formato_fecha.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';
import 'detalle_reporte_pantalla.dart';

/// Confirmación después de enviar un reporte (boceto 08).
class ReporteEnviadoPantalla extends StatelessWidget {
  const ReporteEnviadoPantalla({super.key, required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    final esOtra = reporte.categoria == CategoriaReporte.otra;
    final categoria = esOtra ? '${reporte.nombreCategoria} (otra categoría)' : reporte.nombreCategoria;
    final detalle = reporte.colonia.isEmpty ? categoria : '$categoria · ${reporte.colonia}';

    return PantallaHoja(
      titulo: 'Nuevo reporte',
      iconoRegresar: Icons.close_rounded,
      pie: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BotonUrbo(
            texto: 'Ver mi reporte',
            alPresionar: () => reemplazar(context, DetalleReportePantalla(reporteId: reporte.id)),
          ),
          const SizedBox(height: 10),
          BotonUrbo(texto: 'Volver al inicio', tipo: TipoBoton.contorno, alPresionar: () => volverAlInicio(context)),
        ],
      ),
      cuerpo: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        children: [
          Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(color: UrboColores.resueltoSuave, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Container(
                width: 70,
                height: 70,
                decoration: const BoxDecoration(color: UrboColores.resuelto, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 38),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '¡Reporte enviado!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text(
            'Quedó registrado como Pendiente. Te avisaremos cuando el comité lo marque como Resuelto.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: UrboColores.borde),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconoCategoria(categoria: reporte.categoria, tamano: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reporte.titulo, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text(detalle, style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
                _Fila(
                  etiqueta: 'Estado',
                  valor: EtiquetaEstado(estado: reporte.estado),
                ),
                const SizedBox(height: 18),
                _Fila(
                  etiqueta: 'Fecha',
                  valor: Text(
                    FormatoFecha.fechaHora(reporte.fechaCreacion),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.etiqueta, required this.valor});

  final String etiqueta;
  final Widget valor;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(etiqueta, style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario)),
      ),
      valor,
    ],
  );
}
