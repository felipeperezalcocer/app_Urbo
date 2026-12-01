import 'package:flutter/material.dart';

import '../../core/modelos/reporte.dart';
import '../../core/servicios/pdf_resumen.dart';
import '../../core/servicios/resumen_mensual.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/utilidades/formato_fecha.dart';
import '../../core/widgets/categoria_estado.dart';
import '../../core/widgets/controles.dart';
import '../../core/widgets/estados.dart';
import '../../core/widgets/mensajes.dart';
import '../../core/widgets/urbo_logo.dart';
import '../datos_panel.dart';
import '../navegador.dart';
import '../panel_app.dart';
import '../widgets/componentes.dart';
import 'detalle_reporte_panel.dart';

/// Dashboard del resumen mensual, descargable en PDF.
///
/// Se calcula con los reportes que el panel ya tiene en memoria, así que
/// cambiar de mes es instantáneo y no consume lecturas de Firestore.
class ResumenPagina extends StatefulWidget {
  const ResumenPagina({super.key});

  @override
  State<ResumenPagina> createState() => _ResumenPaginaState();
}

class _ResumenPaginaState extends State<ResumenPagina> {
  final _mesActual = DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime _mes = _mesActual;
  bool _generando = false;

  /// Primer mes con reportes (no tiene sentido ir más atrás).
  DateTime get _primerMes {
    final reportes = DatosPanel.instancia.reportes ?? const <Reporte>[];
    if (reportes.isEmpty) return _mesActual;
    final primero = reportes.last.fechaCreacion; // la lista viene de más nuevo a más viejo
    return DateTime(primero.year, primero.month);
  }

  void _cambiarMes(int delta) => setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  Future<void> _descargar(ResumenMensual resumen) async {
    setState(() => _generando = true);
    try {
      final logo = await UrboLogo.bytesEnBlanco();
      final bytes = await generarPdfResumen(resumen, logo: logo);
      final mes = resumen.mes.month.toString().padLeft(2, '0');
      descargarArchivo(bytes, nombre: 'URBO_resumen_${resumen.mes.year}_$mes.pdf');
    } catch (e) {
      mostrarMensaje('No se pudo generar el PDF. ${mensajeDeError(e)}');
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DatosPanel.instancia,
      builder: (context, _) {
        final resumen = ResumenMensual.delMes(_mes, DatosPanel.instancia.reportes ?? const []);
        return ContenidoPagina(
          children: [
            EncabezadoPagina(
              titulo: 'Resumen mensual',
              subtitulo: 'Indicadores del mes y reporte descargable en PDF',
              accion: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _SelectorMes(
                    mes: _mes,
                    alAnterior: _mes.isAfter(_primerMes) ? () => _cambiarMes(-1) : null,
                    alSiguiente: _mes.isBefore(_mesActual) ? () => _cambiarMes(1) : null,
                  ),
                  SizedBox(
                    width: 190,
                    child: BotonUrbo(
                      texto: 'Descargar PDF',
                      icono: Icons.download_rounded,
                      alto: 44,
                      cargando: _generando,
                      alPresionar: () => _descargar(resumen),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            ..._contenido(context, resumen),
          ],
        );
      },
    );
  }

  List<Widget> _contenido(BuildContext context, ResumenMensual r) {
    if (r.total == 0) {
      return [
        TarjetaPanel(
          child: EstadoVacio(
            icono: Icons.bar_chart_rounded,
            titulo: 'Sin reportes en ${FormatoFecha.mesAnio(r.mes).toLowerCase()}',
            mensaje: 'No se registraron reportes este mes. Aun así puedes descargar el PDF.',
          ),
        ),
      ];
    }

    final variacion = r.variacionPorcentaje;
    final promedio = r.promedioDiasResolucion;
    final pendientes = r.porEstado[EstadoReporte.pendiente]!;
    final enProceso = r.porEstado[EstadoReporte.enProceso]!;

    return [
      FilaTarjetas(
        children: [
          TarjetaIndicador(
            etiqueta: 'Reportes del mes',
            valor: '${r.total}',
            detalle: variacion == null
                ? 'Mes anterior: ${r.totalMesAnterior ?? '—'}'
                : '${variacion >= 0 ? '+' : ''}$variacion% vs mes anterior',
            icono: Icons.format_list_bulleted_rounded,
          ),
          TarjetaIndicador(
            etiqueta: 'Resueltos',
            valor: '${r.resueltos}',
            detalle: '${r.tasaResolucion}% del mes',
            icono: Icons.check_rounded,
            fondoIcono: UrboColores.resueltoSuave,
            colorIcono: UrboColores.resueltoTexto,
          ),
          TarjetaIndicador(
            etiqueta: 'En curso',
            valor: '${pendientes + enProceso}',
            detalle: '$pendientes pendientes · $enProceso en proceso',
            icono: Icons.schedule_rounded,
            fondoIcono: UrboColores.enProcesoSuave,
            colorIcono: UrboColores.enProcesoTexto,
          ),
          TarjetaIndicador(
            etiqueta: 'Tiempo de solución',
            valor: promedio == null ? '—' : '${promedio.toStringAsFixed(1)} d',
            detalle: 'promedio en días',
            icono: Icons.timer_outlined,
          ),
        ],
      ),
      const SizedBox(height: 24),
      _DosColumnas(
        izquierda: _Bloque(
          titulo: 'Reportes por estado',
          subtitulo: 'Estado actual de los reportes creados este mes',
          child: GraficaEstados(conteo: r.conteo),
        ),
        derecha: _Bloque(
          titulo: 'Reportes por categoría',
          subtitulo: r.otrasCategorias.isEmpty
              ? 'Total: ${r.total}'
              : '“Otras” incluye: ${r.otrasCategorias.map((e) => '${e.key.toLowerCase()} (${e.value})').join(', ')}',
          child: GraficaCategorias(conteo: r.conteo),
        ),
      ),
      const SizedBox(height: 24),
      _DosColumnas(
        izquierda: _Bloque(
          titulo: 'Reportes por semana',
          subtitulo: 'Días del mes',
          child: _GraficaSemanas(valores: r.porSemana, etiquetas: r.etiquetasSemanas),
        ),
        derecha: _Bloque(
          titulo: 'Colonias con más reportes',
          subtitulo: 'Detectadas en la dirección de cada reporte',
          child: r.colonias.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Ningún reporte del mes indica la colonia.',
                    style: TextStyle(color: UrboColores.textoSecundario),
                  ),
                )
              : Column(
                  children: [
                    for (final c in r.colonias)
                      FilaBarra(
                        inicio: const Icon(Icons.location_on_outlined, color: UrboColores.textoSecundario),
                        etiqueta: c.key,
                        valor: c.value,
                        maximo: r.colonias.first.value,
                      ),
                  ],
                ),
        ),
      ),
      const SizedBox(height: 24),
      _Bloque(
        titulo: 'Reportes del mes (${r.total})',
        subtitulo: 'Del más reciente al más antiguo. Toca uno para ver su detalle.',
        child: Column(
          children: [
            for (final reporte in r.reportes)
              _FilaReporteMes(reporte: reporte, alTocar: () => abrirDetalleReporte(context, reporte.id)),
          ],
        ),
      ),
    ];
  }
}

/// "‹  Octubre 2026  ›"
class _SelectorMes extends StatelessWidget {
  const _SelectorMes({required this.mes, required this.alAnterior, required this.alSiguiente});

  final DateTime mes;
  final VoidCallback? alAnterior;
  final VoidCallback? alSiguiente;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: UrboColores.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(onPressed: alAnterior, tooltip: 'Mes anterior', icon: const Icon(Icons.chevron_left_rounded)),
          SizedBox(
            width: 140,
            child: Text(
              FormatoFecha.mesAnio(mes),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(onPressed: alSiguiente, tooltip: 'Mes siguiente', icon: const Icon(Icons.chevron_right_rounded)),
        ],
      ),
    );
  }
}

/// Dos bloques lado a lado en pantalla ancha, uno bajo otro en angosta.
class _DosColumnas extends StatelessWidget {
  const _DosColumnas({required this.izquierda, required this.derecha});

  final Widget izquierda;
  final Widget derecha;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 1000
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: izquierda),
                  const SizedBox(width: 24),
                  Expanded(child: derecha),
                ],
              ),
            )
          : Column(children: [izquierda, const SizedBox(height: 24), derecha]),
    );
  }
}

class _Bloque extends StatelessWidget {
  const _Bloque({required this.titulo, required this.subtitulo, required this.child});

  final String titulo;
  final String subtitulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitulo, style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// Columnas con los reportes de cada semana del mes.
class _GraficaSemanas extends StatelessWidget {
  const _GraficaSemanas({required this.valores, required this.etiquetas});

  final List<int> valores;
  final List<String> etiquetas;

  static const _altoMaximo = 150.0;

  @override
  Widget build(BuildContext context) {
    final maximo = valores.fold(0, (a, b) => a > b ? a : b);
    return SizedBox(
      // Espacio para el número de arriba y la etiqueta de abajo.
      height: _altoMaximo + 60,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < valores.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${valores[i]}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Container(
                    width: 36,
                    // Altura mínima de 4 para que una semana en cero siga viéndose.
                    height: maximo == 0 ? 4 : 4 + (_altoMaximo - 4) * valores[i] / maximo,
                    decoration: BoxDecoration(
                      color: valores[i] == 0 ? UrboColores.borde : UrboColores.negro,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Días ${etiquetas[i]}',
                    style: const TextStyle(fontSize: 12, color: UrboColores.textoSecundario),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaReporteMes extends StatelessWidget {
  const _FilaReporteMes({required this.reporte, required this.alTocar});

  final Reporte reporte;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    return InkWell(
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: UrboColores.bordeSuave)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 92,
              child: Text(
                FormatoFecha.fecha(r.fechaCreacion),
                style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
              ),
            ),
            IconoCategoria(categoria: r.categoria, tamano: 28),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Text(
                r.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                r.colonia.isEmpty ? '—' : r.colonia,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
              ),
            ),
            EtiquetaEstado(estado: r.estado),
          ],
        ),
      ),
    );
  }
}
