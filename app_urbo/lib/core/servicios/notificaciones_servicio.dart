import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../modelos/notificacion.dart';
import '../modelos/usuario.dart';

/// Notificaciones dentro de la app (`usuarios/{uid}/notificaciones`).
class NotificacionesServicio {
  NotificacionesServicio._();

  static final instancia = NotificacionesServicio._();

  CollectionReference<Map<String, dynamic>> _de(String uid) =>
      FirebaseFirestore.instance.collection(Usuario.coleccion).doc(uid).collection(Notificacion.subcoleccion);

  /// Últimas notificaciones del usuario, de la más nueva a la más vieja.
  Stream<List<Notificacion>> deUsuario(String uid, {int limite = 50}) => _de(uid)
      .orderBy('fecha', descending: true)
      .limit(limite)
      .snapshots()
      .map((s) => s.docs.map(Notificacion.desdeFirestore).toList());

  /// Cantidad de notificaciones sin leer (para el punto rojo del menú).
  Stream<int> noLeidas(String uid) => _de(uid).where('leida', isEqualTo: false).snapshots().map((s) => s.size);

  /// Marca una notificación como leída. No espera al servidor: el cambio se
  /// ve al instante y Firestore lo sincroniza en segundo plano.
  void marcarLeida(String uid, String id) {
    _de(uid).doc(id).update({'leida': true}).catchError(_registrarError);
  }

  /// Marca como leídas todas las notificaciones indicadas en un solo lote.
  void marcarTodasLeidas(String uid, Iterable<Notificacion> notificaciones) {
    final lote = FirebaseFirestore.instance.batch();
    var hayCambios = false;
    for (final n in notificaciones.where((n) => !n.leida)) {
      lote.update(_de(uid).doc(n.id), {'leida': true});
      hayCambios = true;
    }
    if (hayCambios) lote.commit().catchError(_registrarError);
  }

  static void _registrarError(Object e) => debugPrint('Notificaciones: $e');
}
