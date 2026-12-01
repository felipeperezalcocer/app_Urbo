import 'package:flutter/material.dart';

import '../../core/modelos/reporte.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/utilidades/formato_fecha.dart';
import '../../core/utilidades/texto.dart';
import '../../core/widgets/categoria_estado.dart';
import '../../core/widgets/estados.dart';
import '../../core/widgets/mensajes.dart';
import '../datos_panel.dart';
import '../panel_app.dart';
import '../servicio_panel.dart';
import '../widgets/componentes.dart';
import 'detalle_reporte_panel.dart';

/// Filtro del selector "Estado". "Archivados" muestra los que se sacaron de la lista.
enum _FiltroEstado {
  todos('Todos'),
  pendiente('Pendiente'),
  enProceso('En proceso'),
  resuelto('Resuelto'),
  archivados('Archivados');

  const _FiltroEstado(this.nombre);

  final String nombre;
}

/// Lista de reportes del panel (boceto W2).
class ReportesPagina extends StatefulWidget {
  const ReportesPagina({super.key});

  @override
  State<ReportesPagina> createState() => _ReportesPaginaState();
}

class _ReportesPaginaState extends State<ReportesPagina> {
  static const _porPagina = 8;

  final _datos = DatosPanel.instancia;
  CategoriaReporte? _categoria;
  _FiltroEstado _estado = _FiltroEstado.todos;
  bool _recientesPrimero = true;
  String _busqueda = '';
  int _pagina = 0;

  /// Ids de los reportes marcados con la casilla.
  final _seleccion = <String>{};

  /// Aplica búsqueda, filtros y orden a todos los reportes.
  List<Reporte> _filtrar(List<Reporte> todos) {
    final consulta = Texto.normalizar(_busqueda.trim());
    final lista = todos.where((r) {
      if (_estado == _FiltroEstado.archivados) {
        if (!r.archivado) return false;
      } else {
        if (r.archivado) return false;
        if (_estado != _FiltroEstado.todos && r.estado.name != _estado.name) return false;
      }
      if (_categoria != null && r.categoria != _categoria) return false;
      if (consulta.isEmpty) return true;
      return Texto.normalizar(
        '${r.titulo} ${r.direccion} ${r.descripcion} ${r.autorNombre} ${r.nombreCategoria}',
      ).contains(consulta);
    }).toList();
    // Los datos ya vienen del más reciente al más antiguo.
    return _recientesPrimero ? lista : lista.reversed.toList();
  }

  /// Cambia un filtro y regresa a la primera página.
  void _filtro(VoidCallback cambio) => setState(() {
    cambio();
    _pagina = 0;
  });

  /// Muestra el resultado de una acción (o el aviso de sin conexión).
  void _avisar(bool confirmado, String texto) =>
      mostrarMensaje(confirmado ? texto : 'Conexión lenta o sin internet: el cambio se aplicará automáticamente.');

  Future<void> _cambiarEstado(List<Reporte> reportes, EstadoReporte nuevo, {bool preguntar = false}) async {
    final aCambiar = reportes.where((r) => r.estado != nuevo).toList();
    if (aCambiar.isEmpty) return;
    if (preguntar) {
      final ok = await confirmar(
        context,
        titulo: '¿Cambiar ${aCambiar.length} ${aCambiar.length == 1 ? 'reporte' : 'reportes'} a ${nuevo.nombre}?',
        mensaje: 'Cada vecino recibirá una notificación con el nuevo estado de su reporte.',
        textoConfirmar: 'Cambiar',
        icono: Icons.sync_alt_rounded,
        peligroso: false,
      );
      if (!ok) return;
    }
    try {
      final confirmado = await ServicioPanel.instancia.cambiarEstado(aCambiar, nuevo);
      _avisar(
        confirmado,
        aCambiar.length == 1
            ? 'Estado actualizado. Se avisó a ${aCambiar.first.autorNombre}.'
            : '${aCambiar.length} reportes cambiaron a ${nuevo.nombre}.',
      );
      setState(_seleccion.clear);
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    }
  }

  Future<void> _eliminar(List<Reporte> reportes) async {
    final ok = await confirmar(
      context,
      titulo: reportes.length == 1 ? '¿Eliminar este reporte?' : '¿Eliminar ${reportes.length} reportes?',
      mensaje: 'Esta acción no se puede deshacer. Se avisará a cada vecino que su reporte fue eliminado.',
      textoConfirmar: 'Eliminar',
    );
    if (!ok) return;
    try {
      final originales = {
        for (final r in reportes)
          if (_datos.duplicados[r.id] case final d?) r.id: d.original,
      };
      final confirmado = await ServicioPanel.instancia.eliminar(reportes, originales: originales);
      _avisar(confirmado, reportes.length == 1 ? 'Reporte eliminado.' : '${reportes.length} reportes eliminados.');
      setState(() => _seleccion.removeAll(reportes.map((r) => r.id)));
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _datos,
      builder: (context, _) {
        final todos = _datos.reportes ?? const <Reporte>[];
        final lista = _filtrar(todos);
        final totalPaginas = (lista.length / _porPagina).ceil();
        final pagina = totalPaginas == 0 ? 0 : _pagina.clamp(0, totalPaginas - 1);
        final visibles = lista.skip(pagina * _porPagina).take(_porPagina).toList();
        // Descarta de la selección los reportes que ya no existen.
        final existentes = {for (final r in todos) r.id};
        _seleccion.removeWhere((id) => !existentes.contains(id));
        final seleccionados = todos.where((r) => _seleccion.contains(r.id)).toList();

        return ContenidoPagina(
          children: [
            EncabezadoPagina(
              titulo: 'Reportes',
              subtitulo: 'Consulta, actualiza el avance y depura los reportes de la colonia',
              enVivo: true,
              accion: CampoBusqueda(
                pista: 'Buscar por título, dirección o vecino',
                alCambiar: (v) => _filtro(() => _busqueda = v),
              ),
            ),
            const SizedBox(height: 28),
            _Indicadores(reportes: todos),
            const SizedBox(height: 24),
            _barraFiltros(),
            const SizedBox(height: 20),
            if (seleccionados.isNotEmpty) ...[
              _BarraAccionesMasivas(
                cantidad: seleccionados.length,
                todaLaPagina: visibles.every((r) => _seleccion.contains(r.id)),
                alCambiarEstado: (e) => _cambiarEstado(seleccionados, e, preguntar: true),
                alEliminar: () => _eliminar(seleccionados),
                alCancelar: () => setState(_seleccion.clear),
              ),
              const SizedBox(height: 16),
            ],
            _TablaReportes(
              visibles: visibles,
              seleccion: _seleccion,
              duplicados: _datos.duplicados.keys.toSet(),
              alSeleccionar: (r) =>
                  setState(() => _seleccion.contains(r.id) ? _seleccion.remove(r.id) : _seleccion.add(r.id)),
              alSeleccionarPagina: (todas) => setState(() {
                final ids = visibles.map((r) => r.id);
                todas ? _seleccion.addAll(ids) : _seleccion.removeAll(ids);
              }),
              alCambiarEstado: (r, e) => _cambiarEstado([r], e),
              alEliminar: (r) => _eliminar([r]),
              pie: Row(
                children: [
                  Expanded(
                    child: Text(
                      lista.isEmpty
                          ? 'Sin resultados'
                          : 'Mostrando ${pagina * _porPagina + 1}–${pagina * _porPagina + visibles.length} '
                                'de ${lista.length} reportes',
                      style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                    ),
                  ),
                  Paginacion(pagina: pagina, totalPaginas: totalPaginas, alCambiar: (p) => setState(() => _pagina = p)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _barraFiltros() {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ChipFiltro(texto: 'Todas', activo: _categoria == null, alTocar: () => _filtro(() => _categoria = null)),
            for (final c in CategoriaReporte.values)
              ChipFiltro(
                texto: c == CategoriaReporte.otra ? 'Otras' : c.nombre,
                activo: _categoria == c,
                alTocar: () => _filtro(() => _categoria = c),
              ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SelectorOpcion<_FiltroEstado>(
              prefijo: 'Estado: ',
              valor: _estado,
              opciones: {for (final f in _FiltroEstado.values) f: f.nombre},
              alCambiar: (f) => _filtro(() => _estado = f),
            ),
            SelectorOpcion<bool>(
              valor: _recientesPrimero,
              opciones: const {true: 'Más recientes', false: 'Más antiguos'},
              alCambiar: (v) => _filtro(() => _recientesPrimero = v),
            ),
          ],
        ),
      ],
    );
  }
}

/// Las 4 tarjetas de arriba: total, pendientes, en proceso y resueltos.
class _Indicadores extends StatelessWidget {
  const _Indicadores({required this.reportes});

  final List<Reporte> reportes;

  @override
  Widget build(BuildContext context) {
    final total = reportes.length;
    final haceUnaSemana = DateTime.now().subtract(const Duration(days: 7));
    final estaSemana = reportes.where((r) => r.fechaCreacion.isAfter(haceUnaSemana)).length;
    int cuantos(EstadoReporte e) => reportes.where((r) => r.estado == e).length;
    String porcentaje(int n) => '${total == 0 ? 0 : (n * 100 / total).round()}% del total';
    final pendientes = cuantos(EstadoReporte.pendiente);
    final enProceso = cuantos(EstadoReporte.enProceso);
    final resueltos = cuantos(EstadoReporte.resuelto);

    return FilaTarjetas(
      children: [
        TarjetaIndicador(
          etiqueta: 'Total de reportes',
          valor: '$total',
          detalle: '+$estaSemana esta semana',
          icono: Icons.format_list_bulleted_rounded,
        ),
        TarjetaIndicador(
          etiqueta: 'Pendientes',
          valor: '$pendientes',
          detalle: porcentaje(pendientes),
          icono: Icons.schedule_rounded,
          fondoIcono: UrboColores.pendienteSuave,
          colorIcono: UrboColores.pendienteTexto,
        ),
        TarjetaIndicador(
          etiqueta: 'En proceso',
          valor: '$enProceso',
          detalle: porcentaje(enProceso),
          icono: Icons.bar_chart_rounded,
          fondoIcono: UrboColores.enProcesoSuave,
          colorIcono: UrboColores.enProcesoTexto,
        ),
        TarjetaIndicador(
          etiqueta: 'Resueltos',
          valor: '$resueltos',
          detalle: porcentaje(resueltos),
          icono: Icons.check_rounded,
          fondoIcono: UrboColores.resueltoSuave,
          colorIcono: UrboColores.resueltoTexto,
        ),
      ],
    );
  }
}

/// Barra negra que aparece al seleccionar reportes.
class _BarraAccionesMasivas extends StatelessWidget {
  const _BarraAccionesMasivas({
    required this.cantidad,
    required this.todaLaPagina,
    required this.alCambiarEstado,
    required this.alEliminar,
    required this.alCancelar,
  });

  final int cantidad;
  final bool todaLaPagina;
  final ValueChanged<EstadoReporte> alCambiarEstado;
  final VoidCallback alEliminar;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: UrboColores.negro, borderRadius: BorderRadius.circular(12)),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Casilla(valor: todaLaPagina ? true : null, sobreNegro: true, alCambiar: alCancelar),
              const SizedBox(width: 10),
              Text(
                '$cantidad ${cantidad == 1 ? 'reporte seleccionado' : 'reportes seleccionados'}',
                style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 14),
              const Text(
                'Cambia su estado de una sola vez',
                style: TextStyle(color: UrboColores.textoMenuSecundario, fontSize: 13),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PopupMenuButton<EstadoReporte>(
                tooltip: '',
                onSelected: alCambiarEstado,
                position: PopupMenuPosition.under,
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                itemBuilder: (_) => [
                  for (final e in EstadoReporte.values)
                    PopupMenuItem(
                      value: e,
                      child: _OpcionEstado(estado: e),
                    ),
                ],
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Cambiar estado a…', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      SizedBox(width: 10),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: alEliminar,
                style: FilledButton.styleFrom(
                  backgroundColor: UrboColores.rojo,
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Eliminar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: alCancelar,
                style: TextButton.styleFrom(foregroundColor: UrboColores.deshabilitado),
                child: const Text('Cancelar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Punto de color + nombre del estado (para los menús).
class _OpcionEstado extends StatelessWidget {
  const _OpcionEstado({required this.estado});

  final EstadoReporte estado;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(radius: 5, backgroundColor: UrboColores.deEstado(estado)),
      const SizedBox(width: 10),
      Text(estado.nombre, style: const TextStyle(fontSize: 13.5)),
    ],
  );
}

/// Tabla de reportes con casillas, estado editable y acciones.
class _TablaReportes extends StatelessWidget {
  const _TablaReportes({
    required this.visibles,
    required this.seleccion,
    required this.duplicados,
    required this.alSeleccionar,
    required this.alSeleccionarPagina,
    required this.alCambiarEstado,
    required this.alEliminar,
    required this.pie,
  });

  final List<Reporte> visibles;
  final Set<String> seleccion;
  final Set<String> duplicados;
  final ValueChanged<Reporte> alSeleccionar;
  final ValueChanged<bool> alSeleccionarPagina;
  final void Function(Reporte, EstadoReporte) alCambiarEstado;
  final ValueChanged<Reporte> alEliminar;
  final Widget pie;

  /// Ancho mínimo; en pantallas más angostas la tabla se desplaza de lado.
  static const _anchoMinimo = 1040.0;

  @override
  Widget build(BuildContext context) {
    final marcadas = visibles.where((r) => seleccion.contains(r.id)).length;
    final casillaPagina = marcadas == 0 ? false : (marcadas == visibles.length ? true : null);

    final tabla = Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFAFAFA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            border: Border(bottom: BorderSide(color: UrboColores.borde)),
          ),
          child: _Fila(
            alto: 48,
            celdas: [
              Casilla(
                valor: visibles.isEmpty ? false : casillaPagina,
                alCambiar: () => alSeleccionarPagina(casillaPagina != true),
              ),
              for (final t in ['Título', 'Categoría', 'Dirección', 'Reportó', 'Fecha', 'Estado', 'Acciones'])
                Text(
                  t,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: UrboColores.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
        if (visibles.isEmpty)
          const EstadoVacio(icono: Icons.inbox_outlined, titulo: 'No hay reportes con estos filtros')
        else
          for (final r in visibles)
            _FilaReporte(
              reporte: r,
              seleccionado: seleccion.contains(r.id),
              duplicado: duplicados.contains(r.id),
              alSeleccionar: () => alSeleccionar(r),
              alCambiarEstado: (e) => alCambiarEstado(r, e),
              alEliminar: () => alEliminar(r),
            ),
      ],
    );

    return TarjetaPanel(
      relleno: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= _anchoMinimo
                ? tabla
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: _anchoMinimo, child: tabla),
                  ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 14), child: pie),
        ],
      ),
    );
  }
}

/// Distribuye las 8 columnas de la tabla con anchos fijos o proporcionales.
class _Fila extends StatelessWidget {
  const _Fila({required this.celdas, required this.alto});

  final List<Widget> celdas;
  final double alto;

  @override
  Widget build(BuildContext context) {
    assert(celdas.length == 8);
    return SizedBox(
      height: alto,
      child: Row(
        children: [
          const SizedBox(width: 16),
          SizedBox(width: 32, child: celdas[0]),
          const SizedBox(width: 8),
          Expanded(flex: 25, child: celdas[1]),
          const SizedBox(width: 12),
          Expanded(flex: 16, child: celdas[2]),
          const SizedBox(width: 12),
          Expanded(flex: 23, child: celdas[3]),
          const SizedBox(width: 12),
          Expanded(flex: 13, child: celdas[4]),
          const SizedBox(width: 12),
          SizedBox(width: 86, child: celdas[5]),
          SizedBox(width: 120, child: celdas[6]),
          SizedBox(width: 76, child: celdas[7]),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _FilaReporte extends StatelessWidget {
  const _FilaReporte({
    required this.reporte,
    required this.seleccionado,
    required this.duplicado,
    required this.alSeleccionar,
    required this.alCambiarEstado,
    required this.alEliminar,
  });

  final Reporte reporte;
  final bool seleccionado;
  final bool duplicado;
  final VoidCallback alSeleccionar;
  final ValueChanged<EstadoReporte> alCambiarEstado;
  final VoidCallback alEliminar;

  static const _texto = TextStyle(fontSize: 13.5, color: UrboColores.negro);

  /// Botón de icono de 36 px (en web no hace falta el área táctil de 48 px).
  static final _botonCompacto = IconButton.styleFrom(
    minimumSize: const Size.square(36),
    fixedSize: const Size.square(36),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
  static const _textoGris = TextStyle(fontSize: 13.5, color: UrboColores.textoSecundario);

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    return Material(
      color: seleccionado ? const Color(0xFFF6F6F6) : Colors.white,
      child: InkWell(
        onTap: () => abrirDetalleReporte(context, r.id),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: UrboColores.bordeSuave)),
          ),
          child: _Fila(
            alto: 64,
            celdas: [
              Casilla(valor: seleccionado, alCambiar: alSeleccionar),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  if (duplicado) ...[const SizedBox(height: 4), const EtiquetaDuplicado()],
                ],
              ),
              Row(
                children: [
                  IconoCategoria(categoria: r.categoria, tamano: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.nombreCategoria, maxLines: 1, overflow: TextOverflow.ellipsis, style: _texto),
                        if (r.categoria == CategoriaReporte.otra)
                          const Text('Otra categoría', style: TextStyle(fontSize: 11, color: UrboColores.textoTenue)),
                      ],
                    ),
                  ),
                ],
              ),
              Text(r.direccion, maxLines: 2, overflow: TextOverflow.ellipsis, style: _textoGris),
              Text(r.autorNombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: _texto),
              Text(FormatoFecha.fecha(r.fechaCreacion), style: _textoGris),
              Align(
                alignment: Alignment.centerLeft,
                child: SelectorEstado(estado: r.estado, alCambiar: alCambiarEstado),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Ver detalle',
                    // Botones compactos: dos caben en la columna de 76 px.
                    style: _botonCompacto,
                    onPressed: () => abrirDetalleReporte(context, r.id),
                    icon: const Icon(Icons.visibility_outlined, size: 20, color: UrboColores.textoSecundario),
                  ),
                  IconButton(
                    tooltip: 'Eliminar',
                    style: _botonCompacto,
                    onPressed: alEliminar,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: UrboColores.textoSecundario),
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

/// Etiqueta naranja "Posible duplicado".
class EtiquetaDuplicado extends StatelessWidget {
  const EtiquetaDuplicado({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: UrboColores.enProcesoSuave, borderRadius: BorderRadius.circular(9)),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.copy_rounded, size: 11, color: UrboColores.enProcesoTexto),
          SizedBox(width: 4),
          Text(
            'Posible duplicado',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: UrboColores.enProcesoTexto),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta de estado con flecha que abre un menú para cambiarlo.
class SelectorEstado extends StatelessWidget {
  const SelectorEstado({super.key, required this.estado, required this.alCambiar});

  final EstadoReporte estado;
  final ValueChanged<EstadoReporte> alCambiar;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<EstadoReporte>(
      tooltip: 'Cambiar estado',
      initialValue: estado,
      onSelected: (e) {
        if (e != estado) alCambiar(e);
      },
      position: PopupMenuPosition.under,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      itemBuilder: (_) => [
        for (final e in EstadoReporte.values)
          PopupMenuItem(
            value: e,
            child: _OpcionEstado(estado: e),
          ),
      ],
      child: Container(
        height: 24,
        padding: const EdgeInsets.only(left: 10, right: 6),
        decoration: BoxDecoration(color: UrboColores.deEstado(estado), borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(estado.nombre, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
          ],
        ),
      ),
    );
  }
}
