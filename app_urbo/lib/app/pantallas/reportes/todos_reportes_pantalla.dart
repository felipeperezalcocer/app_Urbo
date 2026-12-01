import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/texto.dart';
import '../../navegacion.dart';
import '../../../core/widgets/estados.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';
import 'detalle_reporte_pantalla.dart';

/// Lista de reportes de la colonia con búsqueda y filtro por categoría.
///
/// Firestore no tiene búsqueda de texto, así que se descargan los reportes
/// más recientes ([_limite]) y se filtran en el teléfono. Para una colonia
/// esto es rápido y evita pagar un servicio de búsqueda externo.
class TodosReportesPantalla extends StatefulWidget {
  const TodosReportesPantalla({super.key, this.filtroInicial, this.enfocarBusqueda = false});

  final CategoriaReporte? filtroInicial;

  /// Abre el teclado directamente (al tocar "Buscar reporte" en Inicio).
  final bool enfocarBusqueda;

  @override
  State<TodosReportesPantalla> createState() => _TodosReportesPantallaState();
}

class _TodosReportesPantallaState extends State<TodosReportesPantalla> {
  static const _limite = 300;

  final _reportes = ReportesServicio.instancia.recientes(limite: _limite);
  final _busqueda = TextEditingController();
  late CategoriaReporte? _filtro = widget.filtroInicial;
  String _textoBuscado = '';

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  /// Aplica el filtro de categoría y el texto buscado (sin importar acentos).
  List<Reporte> _filtrar(List<Reporte> reportes) {
    final consulta = Texto.normalizar(_textoBuscado.trim());
    return reportes.where((r) {
      if (_filtro != null && r.categoria != _filtro) return false;
      if (consulta.isEmpty) return true;
      final contenido = Texto.normalizar('${r.titulo} ${r.direccion} ${r.descripcion} ${r.nombreCategoria}');
      return contenido.contains(consulta);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Reportes de la colonia',
      cuerpo: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: TextField(
              controller: _busqueda,
              autofocus: widget.enfocarBusqueda,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _textoBuscado = v),
              style: const TextStyle(fontSize: 14.5),
              decoration: InputDecoration(
                hintText: 'Buscar por título, dirección o colonia',
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                suffixIcon: _textoBuscado.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Borrar búsqueda',
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _busqueda.clear();
                          setState(() => _textoBuscado = '');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(21),
                  borderSide: const BorderSide(color: UrboColores.borde),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(21),
                  borderSide: const BorderSide(color: UrboColores.borde),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(21),
                  borderSide: const BorderSide(color: UrboColores.negro, width: 1.4),
                ),
              ),
            ),
          ),
          FiltrosCategoria(seleccion: _filtro, alCambiar: (c) => setState(() => _filtro = c)),
          const SizedBox(height: 14),
          Expanded(
            child: StreamBuilder<List<Reporte>>(
              stream: _reportes,
              builder: (context, s) {
                if (s.hasError) {
                  return const EstadoVacio(
                    icono: Icons.wifi_off_rounded,
                    titulo: 'No se pudieron cargar los reportes',
                    mensaje: 'Revisa tu conexión a internet.',
                  );
                }
                if (!s.hasData) return const Cargando();
                final lista = _filtrar(s.data!);
                if (lista.isEmpty) {
                  return const SingleChildScrollView(
                    child: EstadoVacio(
                      icono: Icons.search_off_rounded,
                      titulo: 'Sin resultados',
                      mensaje: 'Prueba con otra palabra o quita el filtro de categoría.',
                    ),
                  );
                }
                return ListView.separated(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => TarjetaReporte(
                    reporte: lista[i],
                    alTocar: () => abrir(context, DetalleReportePantalla(reporteId: lista[i].id)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
