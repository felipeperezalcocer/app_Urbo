import 'package:flutter/material.dart';

import '../../core/modelos/reporte.dart';
import '../../core/servicios/duplicados.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/utilidades/formato_fecha.dart';
import '../../core/widgets/categoria_estado.dart';
import '../../core/widgets/controles.dart';
import '../../core/widgets/estados.dart';
import '../../core/widgets/mensajes.dart';
import '../datos_panel.dart';
import '../panel_app.dart';
import '../servicio_panel.dart';
import '../widgets/componentes.dart';
import 'detalle_reporte_panel.dart';

/// Reportes que parecen repetidos, cada uno junto al original al que se parece.
///
/// El comité decide si elimina el duplicado (el vecino recibe un aviso que lo
/// lleva al reporte original) o si descarta la alerta.
class DuplicadosPagina extends StatelessWidget {
  const DuplicadosPagina({super.key});

  Future<void> _ejecutar(Future<bool> Function() accion, String exito) async {
    try {
      final confirmado = await accion();
      mostrarMensaje(confirmado ? exito : 'Conexión lenta o sin internet: el cambio se aplicará automáticamente.');
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    }
  }

  Future<void> _eliminar(BuildContext context, List<PosibleDuplicado> duplicados) async {
    final uno = duplicados.length == 1;
    final ok = await confirmar(
      context,
      titulo: uno ? '¿Eliminar este duplicado?' : '¿Eliminar ${duplicados.length} duplicados?',
      mensaje: 'Se conservará el reporte original. Cada vecino recibirá un aviso que lo lleva al reporte original.',
      textoConfirmar: 'Eliminar',
    );
    if (!ok) return;
    await _ejecutar(
      () => ServicioPanel.instancia.eliminar(
        duplicados.map((d) => d.reporte),
        originales: {for (final d in duplicados) d.reporte.id: d.original},
      ),
      uno ? 'Duplicado eliminado.' : '${duplicados.length} duplicados eliminados.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DatosPanel.instancia,
      builder: (context, _) {
        final duplicados = DatosPanel.instancia.duplicados.values.toList()
          ..sort((a, b) => b.reporte.fechaCreacion.compareTo(a.reporte.fechaCreacion));
        return ContenidoPagina(
          children: [
            EncabezadoPagina(
              titulo: 'Duplicados',
              subtitulo: 'Reportes con la misma categoría y una dirección o título muy parecidos',
              accion: duplicados.length < 2
                  ? null
                  : SizedBox(
                      width: 240,
                      child: BotonUrbo(
                        texto: 'Eliminar todos (${duplicados.length})',
                        icono: Icons.delete_sweep_outlined,
                        tipo: TipoBoton.peligro,
                        alto: 44,
                        alPresionar: () => _eliminar(context, duplicados),
                      ),
                    ),
            ),
            const SizedBox(height: 28),
            if (duplicados.isEmpty)
              const TarjetaPanel(
                child: EstadoVacio(
                  icono: Icons.check_circle_outline_rounded,
                  titulo: 'No hay posibles duplicados',
                  mensaje: 'Cuando dos vecinos reporten el mismo problema, aparecerán aquí.',
                ),
              )
            else
              for (final d in duplicados)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ParDuplicado(
                    duplicado: d,
                    alVer: (r) => abrirDetalleReporte(context, r.id),
                    alDescartar: () => _ejecutar(
                      () => ServicioPanel.instancia.marcarNoDuplicado(d.reporte),
                      'Listo, ya no se marcará como duplicado.',
                    ),
                    alEliminar: () => _eliminar(context, [d]),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _ParDuplicado extends StatelessWidget {
  const _ParDuplicado({
    required this.duplicado,
    required this.alVer,
    required this.alDescartar,
    required this.alEliminar,
  });

  final PosibleDuplicado duplicado;
  final ValueChanged<Reporte> alVer;
  final VoidCallback alDescartar;
  final VoidCallback alEliminar;

  @override
  Widget build(BuildContext context) {
    final similitud = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: UrboColores.enProcesoSuave, borderRadius: BorderRadius.circular(12)),
      child: Text(
        duplicado.distanciaMetros == null
            ? '${(duplicado.similitud * 100).round()}% parecido'
            : 'A ${duplicado.distanciaMetros!.round()} m',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: UrboColores.enProcesoTexto),
      ),
    );
    final nuevo = _Resumen(etiqueta: 'Posible duplicado', reporte: duplicado.reporte, alVer: alVer);
    final original = _Resumen(etiqueta: 'Reporte original', reporte: duplicado.original, alVer: alVer);

    return TarjetaPanel(
      relleno: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 760
                ? Row(
                    children: [
                      Expanded(child: nuevo),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: similitud),
                      Expanded(child: original),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      nuevo,
                      const SizedBox(height: 12),
                      Center(child: similitud),
                      const SizedBox(height: 12),
                      original,
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [
              TextButton(
                onPressed: alDescartar,
                style: TextButton.styleFrom(foregroundColor: UrboColores.negro),
                child: const Text('No es duplicado', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              SizedBox(
                width: 210,
                child: BotonUrbo(
                  texto: 'Eliminar duplicado',
                  icono: Icons.delete_outline_rounded,
                  tipo: TipoBoton.peligro,
                  alto: 40,
                  alPresionar: alEliminar,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Recuadro con los datos principales de un reporte del par.
class _Resumen extends StatelessWidget {
  const _Resumen({required this.etiqueta, required this.reporte, required this.alVer});

  final String etiqueta;
  final Reporte reporte;
  final ValueChanged<Reporte> alVer;

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    return Material(
      color: UrboColores.fondo,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => alVer(r),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: UrboColores.textoTenue,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  IconoCategoria(categoria: r.categoria, tamano: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${r.autorNombre} · ${FormatoFecha.fechaHora(r.fechaCreacion)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                  EtiquetaEstado(estado: r.estado),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: UrboColores.textoTenue),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      r.direccion,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
