import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/estados.dart';
import '../../widgets/barra_inferior.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';
import '../reportes/detalle_reporte_pantalla.dart';
import '../reportes/nuevo_reporte_pantalla.dart';
import '../reportes/todos_reportes_pantalla.dart';

/// Pantalla principal (boceto 04): resumen de estados y reportes recientes.
class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key});

  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla> {
  /// Cuántos reportes recientes se muestran en Inicio.
  static const _limiteRecientes = 30;

  // El stream se crea una sola vez para no abrir consultas nuevas en cada redibujo.
  final _recientes = ReportesServicio.instancia.recientes(limite: _limiteRecientes);
  late Future<Map<EstadoReporte, int>> _conteos;
  CategoriaReporte? _filtro;

  @override
  void initState() {
    super.initState();
    _conteos = ReportesServicio.instancia.conteoPorEstado();
  }

  /// Vuelve a pedir los totales por estado (al deslizar hacia abajo o al
  /// regresar de crear un reporte).
  Future<void> _recargarConteos() async {
    final nuevo = ReportesServicio.instancia.conteoPorEstado();
    // Con llaves: una función flecha devolvería el Future y setState lo rechaza.
    setState(() {
      _conteos = nuevo;
    });
    await nuevo.catchError((_) => <EstadoReporte, int>{});
  }

  void _nuevoReporte() => abrir(context, const NuevoReportePantalla()).then((_) {
    if (mounted) _recargarConteos();
  });

  @override
  Widget build(BuildContext context) {
    final usuario = Sesion.instancia.usuario;
    return PantallaHoja(
      menu: const MenuLateral(),
      encabezado: const _Encabezado(),
      barraInferior: const BarraInferior(),
      botonFlotante: SizedBox.square(
        dimension: 60,
        child: FloatingActionButton(
          onPressed: _nuevoReporte,
          tooltip: 'Nuevo reporte',
          backgroundColor: UrboColores.negro,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
      cuerpo: RefreshIndicator(
        color: UrboColores.negro,
        onRefresh: _recargarConteos,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${usuario?.primerNombre ?? ''}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: UrboColores.negro),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Esto pasa hoy en tu colonia',
                      style: TextStyle(fontSize: 13.5, color: UrboColores.textoSecundario),
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<Map<EstadoReporte, int>>(
                      future: _conteos,
                      builder: (_, s) => ResumenEstados(conteos: s.data),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Reportes recientes',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: UrboColores.negro),
                          ),
                        ),
                        TextButton(
                          onPressed: () => abrir(context, TodosReportesPantalla(filtroInicial: _filtro)),
                          style: TextButton.styleFrom(foregroundColor: UrboColores.textoSecundario),
                          child: const Text('Ver todos', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FiltrosCategoria(seleccion: _filtro, alCambiar: (c) => setState(() => _filtro = c)),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
            StreamBuilder<List<Reporte>>(
              stream: _recientes,
              builder: (context, s) {
                if (s.hasError) {
                  return const SliverToBoxAdapter(
                    child: EstadoVacio(
                      icono: Icons.wifi_off_rounded,
                      titulo: 'No se pudieron cargar los reportes',
                      mensaje: 'Revisa tu conexión a internet.',
                    ),
                  );
                }
                if (!s.hasData) return const SliverToBoxAdapter(child: Cargando());
                final lista = _filtro == null ? s.data! : s.data!.where((r) => r.categoria == _filtro).toList();
                if (lista.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EstadoVacio(
                      icono: Icons.inbox_outlined,
                      titulo: _filtro == null ? 'Aún no hay reportes' : 'Sin reportes recientes de ${_filtro!.nombre}',
                      mensaje: 'Sé el primero en reportar un problema de tu colonia.',
                      accion: 'Nuevo reporte',
                      alTocarAccion: _nuevoReporte,
                    ),
                  );
                }
                return SliverPadding(
                  // Margen final para que el botón "+" no tape la última tarjeta.
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
                  sliver: SliverList.separated(
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => TarjetaReporte(
                      reporte: lista[i],
                      alTocar: () => abrir(context, DetalleReportePantalla(reporteId: lista[i].id)),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Encabezado de Inicio: buscador + botón del menú con indicador de avisos.
class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.white,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => abrir(context, const TodosReportesPantalla(enfocarBusqueda: true)),
                child: const SizedBox(
                  height: 42,
                  child: Row(
                    children: [
                      SizedBox(width: 14),
                      Icon(Icons.search_rounded, size: 21, color: UrboColores.textoSecundario),
                      SizedBox(width: 8),
                      Text('Buscar reporte', style: TextStyle(fontSize: 14.5, color: UrboColores.textoTenue)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ValueListenableBuilder<int>(
            valueListenable: Sesion.instancia.noLeidas,
            builder: (context, noLeidas, _) => IconButton(
              tooltip: 'Menú',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: Badge(
                isLabelVisible: noLeidas > 0,
                smallSize: 11,
                backgroundColor: UrboColores.indicador,
                child: const Icon(Icons.menu_rounded, color: Colors.white, size: 30),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tres cuadros con el total de reportes por estado, cada uno relleno de su
/// color (amarillo = pendiente, naranja = en proceso, verde = resuelto).
/// Si [conteos] es `null` (cargando o sin conexión) muestra "—".
class ResumenEstados extends StatelessWidget {
  const ResumenEstados({super.key, required this.conteos});

  final Map<EstadoReporte, int>? conteos;

  @override
  Widget build(BuildContext context) {
    final estados = EstadoReporte.values;
    return SizedBox(
      height: 80,
      child: Row(
        children: [
          for (var i = 0; i < estados.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: UrboColores.deEstado(estados[i]),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                // Si el teléfono usa letra muy grande, se reduce en vez de desbordarse.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        conteos?[estados[i]]?.toString() ?? '—',
                        style: const TextStyle(
                          color: UrboColores.negro,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        switch (estados[i]) {
                          EstadoReporte.pendiente => 'Pendientes',
                          EstadoReporte.enProceso => 'En proceso',
                          EstadoReporte.resuelto => 'Resueltos',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: UrboColores.negro, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
