import 'package:cloud_firestore/cloud_firestore.dart';

/// Tipo de notificación; define el icono y el color con que se muestra.
enum TipoNotificacion {
  enviado('enviado'),
  enProceso('en_proceso'),
  resuelto('resuelto'),
  general('general');

  const TipoNotificacion(this.clave);

  final String clave;

  static TipoNotificacion desdeClave(String? clave) =>
      values.firstWhere((t) => t.clave == clave, orElse: () => TipoNotificacion.general);
}

/// Notificación dentro de la app (documento `usuarios/{uid}/notificaciones/{id}`).
///
/// La app crea las de tipo "enviado"; el panel web crea las de cambio de estado.
class Notificacion {
  const Notificacion({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    required this.leida,
    required this.fecha,
    this.reporteId,
  });

  /// Nombre de la subcolección dentro de cada usuario.
  static const subcoleccion = 'notificaciones';

  final String id;
  final TipoNotificacion tipo;
  final String titulo;
  final String mensaje;
  final bool leida;
  final DateTime fecha;

  /// Reporte al que se refiere (para abrir su detalle al tocarla).
  final String? reporteId;

  factory Notificacion.desdeFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final fecha = d['fecha'];
    return Notificacion(
      id: doc.id,
      tipo: TipoNotificacion.desdeClave(d['tipo'] as String?),
      titulo: d['titulo'] as String? ?? '',
      mensaje: d['mensaje'] as String? ?? '',
      leida: d['leida'] as bool? ?? false,
      fecha: fecha is Timestamp ? fecha.toDate() : DateTime.now(),
      reporteId: d['reporteId'] as String?,
    );
  }
}
