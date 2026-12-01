import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/modelos/reporte.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/utilidades/formato_fecha.dart';
import '../../core/utilidades/geo.dart';
import '../../core/widgets/categoria_estado.dart';
import '../../core/widgets/controles.dart';
import '../../core/widgets/estados.dart';
import '../../core/widgets/mapa_ubicacion.dart';
import '../../core/widgets/mensajes.dart';
import '../datos_panel.dart';
import '../navegador.dart';
import '../servicio_panel.dart';

/// Abre el panel lateral con el detalle de un reporte (boceto W3).
Future<void> abrirDetalleReporte(BuildContext context, String reporteId) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar detalle',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (contexto, _, _) => Align(
      alignment: Alignment.centerRight,
      child: _PanelDetalle(reporteId: reporteId, contextoPadre: context),
    ),
    transitionBuilder: (_, animacion, _, hijo) => SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animacion, curve: Curves.easeOutCubic)),
      child: hijo,
    ),
  );
}

/// Descripción de cada estado en el selector.
const _descripciones = {
  EstadoReporte.pendiente: 'Recibido, todavía sin atender',
  EstadoReporte.enProceso: 'El comité ya está gestionando la solución',
  EstadoReporte.resuelto: 'El problema quedó solucionado',
};

class _PanelDetalle extends StatefulWidget {
  const _PanelDetalle({required this.reporteId, required this.contextoPadre});

  final String reporteId;

  /// Contexto de la página, para abrir otro detalle (el reporte original).
  final BuildContext contextoPadre;

  @override
  State<_PanelDetalle> createState() => _PanelDetalleState();
}

class _PanelDetalleState extends State<_PanelDetalle> {
  final _datos = DatosPanel.instancia;

  /// Estado elegido en el selector (se guarda al pulsar "Guardar cambios").
  EstadoReporte? _elegido;
  bool _trabajando = false;

  void _cerrar() => Navigator.of(context).pop();

  /// Ejecuta una acción del servicio mostrando su resultado.
  Future<void> _ejecutar(Future<bool> Function() accion, String exito, {bool cerrar = true}) async {
    setState(() => _trabajando = true);
    try {
      final confirmado = await accion();
      mostrarMensaje(confirmado ? exito : 'Conexión lenta o sin internet: el cambio se aplicará automáticamente.');
      if (cerrar && mounted) _cerrar();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _eliminar(Reporte r, Reporte? original) async {
    final ok = await confirmar(
      context,
      titulo: original == null ? '¿Eliminar este reporte?' : '¿Eliminar por duplicado?',
      mensaje: original == null
          ? 'Esta acción no se puede deshacer. Se avisará al vecino que su reporte fue eliminado.'
          : 'El vecino recibirá un aviso de que su reporte se unificó con “${original.titulo}”.',
      textoConfirmar: 'Eliminar',
    );
    if (!ok) return;
    await _ejecutar(() => ServicioPanel.instancia.eliminar([r], originales: {r.id: ?original}), 'Reporte eliminado.');
  }

  void _verOriginal(String id) {
    _cerrar();
    abrirDetalleReporte(widget.contextoPadre, id);
  }

  @override
  Widget build(BuildContext context) {
    final ancho = math.min(540.0, MediaQuery.sizeOf(context).width);
    return Material(
      color: Colors.white,
      child: SizedBox(
        width: ancho,
        height: double.infinity,
        child: ListenableBuilder(
          listenable: _datos,
          builder: (context, _) {
            final r = _datos.reporte(widget.reporteId);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 28, 20, 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Detalle del reporte', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: _cerrar,
                        icon: const Icon(Icons.close_rounded, color: UrboColores.textoSecundario),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (r == null)
                  const Expanded(
                    child: EstadoVacio(
                      icono: Icons.search_off_rounded,
                      titulo: 'Este reporte ya no existe',
                      mensaje: 'Pudo haber sido eliminado por su autor o por otro administrador.',
                    ),
                  )
                else ...[
                  Expanded(child: _contenido(r)),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 18, 32, 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 120,
                          child: BotonUrbo(texto: 'Cancelar', tipo: TipoBoton.contorno, alto: 44, alPresionar: _cerrar),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 170,
                          child: BotonUrbo(
                            texto: 'Guardar cambios',
                            alto: 44,
                            cargando: _trabajando,
                            alPresionar: _elegido == null || _elegido == r.estado
                                ? null
                                : () => _ejecutar(
                                    () => ServicioPanel.instancia.cambiarEstado([r], _elegido!),
                                    'Estado actualizado. Se avisó a ${r.autorNombre}.',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _contenido(Reporte r) {
    final duplicado = _datos.duplicados[r.id];
    final autor = _datos.usuario(r.autorId);
    final elegido = _elegido ?? r.estado;

    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
      children: [
        Row(
          children: [
            IconoCategoria(categoria: r.categoria, tamano: 56),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.titulo, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    '${r.nombreCategoria} · creado el ${FormatoFecha.fecha(r.fechaCreacion)} '
                    'a la${r.fechaCreacion.hour % 12 == 1 ? '' : 's'} ${FormatoFecha.hora(r.fechaCreacion)}',
                    style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _Ubicacion(reporte: r),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          decoration: BoxDecoration(color: UrboColores.fondo, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              _Dato(icono: Icons.location_on_outlined, etiqueta: 'Dirección', valor: r.direccion),
              if (r.descripcion.isNotEmpty)
                _Dato(icono: Icons.notes_rounded, etiqueta: 'Descripción del problema', valor: r.descripcion),
              _Dato(
                icono: Icons.person_outline_rounded,
                etiqueta: 'Reportó',
                valor: autor == null ? r.autorNombre : '${r.autorNombre} · ${autor.correo}',
              ),
              _Dato(
                icono: Icons.description_outlined,
                etiqueta: 'ID del reporte',
                valor: r.id,
                extremo: IconButton(
                  tooltip: 'Copiar ID',
                  icon: const Icon(Icons.copy_rounded, size: 18, color: UrboColores.textoSecundario),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: r.id));
                    mostrarMensaje('ID copiado.');
                  },
                ),
              ),
            ],
          ),
        ),
        if (duplicado != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFD9A0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.copy_rounded, size: 20, color: UrboColores.enProcesoTexto),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Parece duplicado de “${duplicado.original.titulo}”',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${duplicado.distanciaMetros == null ? 'Misma categoría y dirección parecida' : 'Misma categoría, a ${duplicado.distanciaMetros!.round()} m'} '
                        '(${(duplicado.similitud * 100).round()}%) · '
                        '${duplicado.original.autorNombre}, ${FormatoFecha.fecha(duplicado.original.fechaCreacion)}',
                        style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 16,
                        children: [
                          EnlaceTexto(
                            texto: 'Ver reporte original',
                            tamano: 12.5,
                            alTocar: () => _verOriginal(duplicado.original.id),
                          ),
                          EnlaceTexto(
                            texto: 'No es duplicado',
                            tamano: 12.5,
                            subrayado: false,
                            alTocar: () => _ejecutar(
                              () => ServicioPanel.instancia.marcarNoDuplicado(r),
                              'Listo, ya no se marcará como duplicado.',
                              cerrar: false,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 28),
        const Text('Estado del reporte', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        for (final e in EstadoReporte.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OpcionEstado(
              estado: e,
              elegido: e == elegido,
              actual: e == r.estado,
              alTocar: () => setState(() => _elegido = e),
            ),
          ),
        const SizedBox(height: 4),
        const Row(
          children: [
            Icon(Icons.notifications_none_rounded, size: 18, color: UrboColores.textoSecundario),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Al cambiar el estado, el vecino recibirá una notificación en su teléfono.',
                style: TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const Text('Depurar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            SizedBox(
              width: 236,
              child: BotonUrbo(
                texto: duplicado == null ? 'Eliminar reporte' : 'Eliminar por duplicado',
                icono: Icons.delete_outline_rounded,
                tipo: TipoBoton.peligro,
                alto: 44,
                alPresionar: _trabajando ? null : () => _eliminar(r, duplicado?.original),
              ),
            ),
            if (r.archivado)
              SizedBox(
                width: 170,
                child: BotonUrbo(
                  texto: 'Desarchivar',
                  icono: Icons.unarchive_outlined,
                  tipo: TipoBoton.contorno,
                  alto: 44,
                  alPresionar: () => _ejecutar(() => ServicioPanel.instancia.desarchivar(r), 'Reporte desarchivado.'),
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 150,
                    child: BotonUrbo(
                      texto: 'Archivar',
                      icono: Icons.archive_outlined,
                      tipo: TipoBoton.contorno,
                      alto: 44,
                      alPresionar: r.estado == EstadoReporte.resuelto
                          ? () => _ejecutar(() => ServicioPanel.instancia.archivar([r]), 'Reporte archivado.')
                          : null,
                    ),
                  ),
                  if (r.estado != EstadoReporte.resuelto)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Disponible cuando esté Resuelto',
                        style: TextStyle(fontSize: 11.5, color: UrboColores.textoTenue),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Mapa con el punto exacto del reporte y enlace para abrirlo en Google Maps.
/// Los reportes creados antes del mapa muestran un aviso en su lugar.
class _Ubicacion extends StatelessWidget {
  const _Ubicacion({required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    final punto = reporte.ubicacion;
    if (punto == null) {
      return const AvisoInfo(
        icono: Icons.location_off_outlined,
        texto:
            'Este reporte se creó antes de que la app pidiera la ubicación en el mapa; solo tiene dirección escrita.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(height: 240, child: MapaUbicacion(punto: punto)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.my_location_rounded, size: 16, color: UrboColores.textoSecundario),
            const SizedBox(width: 6),
            Expanded(
              child: SelectableText(
                Geo.texto(punto),
                style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
              ),
            ),
            TextButton.icon(
              onPressed: () => abrirEnlace(Geo.enlaceGoogleMaps(punto)),
              style: TextButton.styleFrom(foregroundColor: UrboColores.negro),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Abrir en Google Maps', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.etiqueta, required this.valor, this.extremo});

  final IconData icono;
  final String etiqueta;
  final String valor;
  final Widget? extremo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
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
                SelectableText(valor, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          ?extremo,
        ],
      ),
    );
  }
}

/// Opción del selector de estado: círculo, color, nombre y descripción.
class _OpcionEstado extends StatelessWidget {
  const _OpcionEstado({required this.estado, required this.elegido, required this.actual, required this.alTocar});

  final EstadoReporte estado;
  final bool elegido;
  final bool actual;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: elegido ? UrboColores.negro : UrboColores.borde, width: elegido ? 1.6 : 1),
      ),
      child: InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: elegido ? UrboColores.negro : UrboColores.deshabilitado,
                    width: elegido ? 2 : 1.6,
                  ),
                ),
                child: elegido ? const CircleAvatar(radius: 5, backgroundColor: UrboColores.negro) : null,
              ),
              const SizedBox(width: 12),
              CircleAvatar(radius: 5, backgroundColor: UrboColores.deEstado(estado)),
              const SizedBox(width: 8),
              Text(estado.nombre, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _descripciones[estado]!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                ),
              ),
              if (actual)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: UrboColores.grisAviso, borderRadius: BorderRadius.circular(10)),
                  child: const Text(
                    'Actual',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: UrboColores.textoSecundario),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
