import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/estados.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';
import 'detalle_reporte_pantalla.dart';
import 'nuevo_reporte_pantalla.dart';

/// Reportes creados por el vecino, con pestañas por estado (boceto 11).
class MisReportesPantalla extends StatefulWidget {
  const MisReportesPantalla({super.key});

  @override
  State<MisReportesPantalla> createState() => _MisReportesPantallaState();
}

class _MisReportesPantallaState extends State<MisReportesPantalla> {
  late final _reportes = ReportesServicio.instancia.deUsuario(Sesion.instancia.uid);

  /// Estado seleccionado en las pestañas; `null` = "Todos".
  EstadoReporte? _estado;

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Mis reportes',
      botonFlotante: SizedBox.square(
        dimension: 60,
        child: FloatingActionButton(
          onPressed: () => abrir(context, const NuevoReportePantalla()),
          tooltip: 'Nuevo reporte',
          backgroundColor: UrboColores.negro,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
      cuerpo: StreamBuilder<List<Reporte>>(
        stream: _reportes,
        builder: (context, s) {
          final todos = s.data ?? const <Reporte>[];
          final lista = _estado == null ? todos : todos.where((r) => r.estado == _estado).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Pestanas(
                  total: todos.length,
                  seleccion: _estado,
                  alCambiar: (e) => setState(() => _estado = e),
                ),
              ),
              const SizedBox(height: 18),
              if (s.hasData && lista.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    '${lista.length} ${lista.length == 1 ? 'reporte' : 'reportes'} · del más reciente al más antiguo',
                    style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
                  ),
                ),
              Expanded(
                child: Builder(
                  builder: (_) {
                    if (s.hasError) {
                      return const EstadoVacio(
                        icono: Icons.wifi_off_rounded,
                        titulo: 'No se pudieron cargar tus reportes',
                        mensaje: 'Revisa tu conexión a internet.',
                      );
                    }
                    if (!s.hasData) return const Cargando();
                    if (lista.isEmpty) {
                      return SingleChildScrollView(
                        child: EstadoVacio(
                          icono: Icons.assignment_outlined,
                          titulo: _estado == null
                              ? 'Aún no has enviado reportes'
                              : 'No tienes reportes en "${_estado!.nombre}"',
                          mensaje: _estado == null ? 'Toca el botón + para reportar un problema de tu colonia.' : null,
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      itemCount: lista.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => TarjetaReporte(
                        reporte: lista[i],
                        conFlecha: true,
                        alTocar: () => abrir(context, DetalleReportePantalla(reporteId: lista[i].id)),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Control segmentado: "Todos (5) | Pendiente | En proceso | Resuelto".
class _Pestanas extends StatelessWidget {
  const _Pestanas({required this.total, required this.seleccion, required this.alCambiar});

  final int total;
  final EstadoReporte? seleccion;
  final ValueChanged<EstadoReporte?> alCambiar;

  @override
  Widget build(BuildContext context) {
    final opciones = <EstadoReporte?>[null, ...EstadoReporte.values];
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: UrboColores.grisPestanas, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final opcion in opciones)
            Expanded(
              flex: opcion == null ? 11 : 10,
              child: GestureDetector(
                onTap: () => alCambiar(opcion),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: opcion == seleccion ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        opcion?.nombre ?? 'Todos ($total)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: opcion == seleccion ? FontWeight.w600 : FontWeight.w400,
                          color: opcion == seleccion ? UrboColores.negro : UrboColores.textoSecundario,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
