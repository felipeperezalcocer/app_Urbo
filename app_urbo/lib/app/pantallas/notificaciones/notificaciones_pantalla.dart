import 'package:flutter/material.dart';

import '../../../core/modelos/notificacion.dart';
import '../../../core/servicios/notificaciones_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/formato_fecha.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../../core/widgets/estados.dart';
import '../../widgets/pantalla_hoja.dart';
import '../reportes/detalle_reporte_pantalla.dart';

/// Lista de notificaciones agrupadas en "Hoy" y "Anteriores" (boceto 12).
class NotificacionesPantalla extends StatefulWidget {
  const NotificacionesPantalla({super.key});

  @override
  State<NotificacionesPantalla> createState() => _NotificacionesPantallaState();
}

class _NotificacionesPantallaState extends State<NotificacionesPantalla> {
  final _uid = Sesion.instancia.uid;
  late final _notificaciones = NotificacionesServicio.instancia.deUsuario(_uid);

  /// Marca la notificación como leída y abre el reporte relacionado.
  void _abrir(Notificacion n) {
    if (!n.leida) NotificacionesServicio.instancia.marcarLeida(_uid, n.id);
    final reporteId = n.reporteId;
    if (reporteId != null && reporteId.isNotEmpty) {
      abrir(context, DetalleReportePantalla(reporteId: reporteId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Notificaciones',
      cuerpo: StreamBuilder<List<Notificacion>>(
        stream: _notificaciones,
        builder: (context, s) {
          final lista = s.data ?? const <Notificacion>[];
          final ahora = DateTime.now();
          final hoy = lista.where((n) => FormatoFecha.esMismoDia(n.fecha, ahora)).toList();
          final anteriores = lista.where((n) => !FormatoFecha.esMismoDia(n.fecha, ahora)).toList();
          final hayNoLeidas = lista.any((n) => !n.leida);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              const AvisoInfo(
                icono: Icons.notifications_none_rounded,
                texto: 'Te avisaremos aquí y en tu teléfono cuando un reporte tuyo cambie de estado o esté Resuelto.',
              ),
              const SizedBox(height: 20),
              if (s.hasError)
                const EstadoVacio(
                  icono: Icons.wifi_off_rounded,
                  titulo: 'No se pudieron cargar tus notificaciones',
                  mensaje: 'Revisa tu conexión a internet.',
                )
              else if (!s.hasData)
                const Cargando()
              else if (lista.isEmpty)
                const EstadoVacio(
                  icono: Icons.notifications_off_outlined,
                  titulo: 'Sin notificaciones',
                  mensaje: 'Cuando envíes un reporte o el comité lo actualice, lo verás aquí.',
                )
              else ...[
                if (hoy.isNotEmpty) ...[
                  _TituloGrupo(
                    texto: 'Hoy',
                    accion: hayNoLeidas ? () => NotificacionesServicio.instancia.marcarTodasLeidas(_uid, lista) : null,
                  ),
                  for (final n in hoy) _TarjetaNotificacion(notificacion: n, alTocar: () => _abrir(n)),
                ],
                if (anteriores.isNotEmpty) ...[
                  if (hoy.isNotEmpty) const SizedBox(height: 14),
                  _TituloGrupo(
                    texto: 'Anteriores',
                    // Si no hay de "Hoy", el botón para marcar va en este grupo.
                    accion: hoy.isEmpty && hayNoLeidas
                        ? () => NotificacionesServicio.instancia.marcarTodasLeidas(_uid, lista)
                        : null,
                  ),
                  for (final n in anteriores) _TarjetaNotificacion(notificacion: n, alTocar: () => _abrir(n)),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TituloGrupo extends StatelessWidget {
  const _TituloGrupo({required this.texto, this.accion});

  final String texto;

  /// "Marcar como leídas" (solo si hay notificaciones sin leer).
  final VoidCallback? accion;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: UrboColores.textoSecundario),
            ),
          ),
          if (accion != null)
            TextButton(
              onPressed: accion,
              style: TextButton.styleFrom(foregroundColor: UrboColores.negro, padding: EdgeInsets.zero),
              child: const Text('Marcar como leídas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class _TarjetaNotificacion extends StatelessWidget {
  const _TarjetaNotificacion({required this.notificacion, required this.alTocar});

  final Notificacion notificacion;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final n = notificacion;
    final (fondoIcono, icono, colorIcono) = switch (n.tipo) {
      TipoNotificacion.resuelto => (UrboColores.resueltoSuave, Icons.check_rounded, const Color(0xFF1E9E4F)),
      TipoNotificacion.enProceso => (
        UrboColores.enProcesoSuave,
        Icons.construction_rounded,
        UrboColores.enProcesoTexto,
      ),
      TipoNotificacion.enviado => (UrboColores.grisAviso, Icons.send_outlined, UrboColores.negro),
      TipoNotificacion.general => (UrboColores.grisAviso, Icons.notifications_none_rounded, UrboColores.negro),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: UrboColores.borde),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: fondoIcono, shape: BoxShape.circle),
                  child: Icon(icono, size: 20, color: colorIcono),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            FormatoFecha.relativa(n.fecha),
                            style: const TextStyle(fontSize: 11.5, color: UrboColores.textoTenue),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              n.mensaje,
                              style: const TextStyle(fontSize: 12.5, height: 1.35, color: UrboColores.textoSecundario),
                            ),
                          ),
                          if (!n.leida) ...[
                            const SizedBox(width: 10),
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: const BoxDecoration(color: UrboColores.negro, shape: BoxShape.circle),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
