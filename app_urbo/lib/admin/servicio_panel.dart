import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/modelos/notificacion.dart';
import '../core/modelos/reporte.dart';
import '../core/modelos/usuario.dart';
import '../core/servicios/escritura.dart';

/// Acciones del comité sobre los reportes: cambiar estado, eliminar,
/// archivar y descartar alertas de duplicado.
///
/// Cada cambio de estado o eliminación crea además una notificación para el
/// vecino que hizo el reporte; la Cloud Function la envía como push.
/// Todas devuelven `false` si el cambio quedó pendiente por falta de conexión.
class ServicioPanel {
  ServicioPanel._();

  static final instancia = ServicioPanel._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _refReporte(String id) => _db.collection(Reporte.coleccion).doc(id);

  DocumentReference<Map<String, dynamic>> _refNotificacion(String uid) =>
      _db.collection(Usuario.coleccion).doc(uid).collection(Notificacion.subcoleccion).doc();

  /// Firestore admite 500 operaciones por lote; cada reporte usa hasta 2.
  static const _reportesPorLote = 200;

  /// Cambia el estado de uno o varios reportes y avisa a cada autor.
  Future<bool> cambiarEstado(Iterable<Reporte> reportes, EstadoReporte nuevo) {
    final aCambiar = reportes.where((r) => r.estado != nuevo).toList();
    return _enLotes(aCambiar, (lote, r) {
      lote.update(_refReporte(r.id), switch (nuevo) {
        EstadoReporte.pendiente => {'estado': nuevo.clave, 'fechaEnProceso': null, 'fechaResuelto': null},
        EstadoReporte.enProceso => {
          'estado': nuevo.clave,
          if (r.fechaEnProceso == null) 'fechaEnProceso': FieldValue.serverTimestamp(),
          'fechaResuelto': null,
        },
        EstadoReporte.resuelto => {'estado': nuevo.clave, 'fechaResuelto': FieldValue.serverTimestamp()},
      });
      _notificar(lote, r, _avisoDeEstado(r, nuevo));
    });
  }

  /// Elimina uno o varios reportes y avisa a sus autores.
  ///
  /// Si se eliminan por duplicados, [originales] indica para cada id el
  /// reporte que sí sigue activo; la notificación del vecino abrirá ese.
  Future<bool> eliminar(Iterable<Reporte> reportes, {Map<String, Reporte> originales = const {}}) {
    return _enLotes(reportes.toList(), (lote, r) {
      lote.delete(_refReporte(r.id));
      final original = originales[r.id];
      _notificar(
        lote,
        r,
        original == null
            ? (TipoNotificacion.general, 'Reporte eliminado', 'El comité eliminó tu reporte “${r.titulo}”.', null)
            : (
                TipoNotificacion.general,
                'Reporte unificado',
                'Tu reporte “${r.titulo}” era igual a “${original.titulo}”. '
                    'Le daremos seguimiento en ese reporte.',
                original.id,
              ),
      );
    });
  }

  /// Archiva reportes resueltos para sacarlos de la lista de trabajo.
  Future<bool> archivar(Iterable<Reporte> reportes) => _enLotes(
    reportes.where((r) => r.estado == EstadoReporte.resuelto).toList(),
    (lote, r) => lote.update(_refReporte(r.id), {'archivado': true, 'fechaArchivado': FieldValue.serverTimestamp()}),
  );

  /// Regresa un reporte archivado a la lista de trabajo.
  Future<bool> desarchivar(Reporte reporte) =>
      esperarEscritura(_refReporte(reporte.id).update({'archivado': false}), limite: const Duration(seconds: 15));

  /// Descarta la alerta "Posible duplicado" de un reporte.
  Future<bool> marcarNoDuplicado(Reporte reporte) =>
      esperarEscritura(_refReporte(reporte.id).update({'noDuplicado': true}), limite: const Duration(seconds: 15));

  /// Texto de la notificación que recibe el vecino al cambiar el estado.
  (TipoNotificacion, String, String, String?) _avisoDeEstado(Reporte r, EstadoReporte nuevo) {
    final donde = r.colonia.isEmpty ? '' : ' en ${r.colonia}';
    return switch (nuevo) {
      EstadoReporte.resuelto => (
        TipoNotificacion.resuelto,
        '¡Reporte resuelto!',
        '“${r.titulo}”$donde cambió a Resuelto. Gracias por reportar.',
        r.id,
      ),
      EstadoReporte.enProceso => (
        TipoNotificacion.enProceso,
        'Reporte en proceso',
        'El comité ya está atendiendo “${r.titulo}”$donde.',
        r.id,
      ),
      EstadoReporte.pendiente => (
        TipoNotificacion.general,
        'Reporte actualizado',
        '“${r.titulo}”$donde volvió a Pendiente.',
        r.id,
      ),
    };
  }

  /// Agrega al lote la notificación para el autor del reporte.
  void _notificar(WriteBatch lote, Reporte r, (TipoNotificacion, String, String, String?) aviso) {
    if (r.autorId.isEmpty) return;
    final (tipo, titulo, mensaje, reporteId) = aviso;
    lote.set(_refNotificacion(r.autorId), {
      'tipo': tipo.clave,
      'titulo': titulo,
      'mensaje': mensaje,
      'reporteId': reporteId,
      'leida': false,
      'fecha': FieldValue.serverTimestamp(),
    });
  }

  /// Aplica [operacion] a cada reporte usando lotes atómicos de Firestore.
  Future<bool> _enLotes(List<Reporte> reportes, void Function(WriteBatch lote, Reporte r) operacion) async {
    var confirmado = true;
    for (var i = 0; i < reportes.length; i += _reportesPorLote) {
      final lote = _db.batch();
      for (final r in reportes.skip(i).take(_reportesPorLote)) {
        operacion(lote, r);
      }
      confirmado &= await esperarEscritura(lote.commit(), limite: const Duration(seconds: 15));
    }
    return confirmado;
  }
}
