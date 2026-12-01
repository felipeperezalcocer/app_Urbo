import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../utilidades/errores.dart';
import 'escritura.dart';

/// Fotos de perfil.
///
/// Se guardan en Firestore (`avatares/{uid}`) como imagen JPEG reducida
/// (~400 px, unos 30 KB) en lugar de Firebase Storage, porque Storage exige
/// el plan de pago Blaze en proyectos nuevos. Van en una colección aparte para
/// que leer el perfil o la lista de usuarios no descargue también las fotos.
class AvatarServicio {
  AvatarServicio._();

  static final instancia = AvatarServicio._();

  static const coleccion = 'avatares';

  /// Tamaño máximo aceptado (también lo validan las reglas de Firestore).
  static const maxBytes = 400 * 1024;

  final _fotos = <String, ValueNotifier<Uint8List?>>{};
  final _suscripciones = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};

  DocumentReference<Map<String, dynamic>> _ref(String uid) => FirebaseFirestore.instance.collection(coleccion).doc(uid);

  /// Foto de un usuario en tiempo real (`null` si no tiene).
  ///
  /// Varias pantallas pueden pedir la misma foto: se comparte una sola
  /// suscripción por usuario.
  ValueListenable<Uint8List?> foto(String uid) {
    return _fotos.putIfAbsent(uid, () {
      final notificador = ValueNotifier<Uint8List?>(null);
      _suscripciones[uid] = _ref(uid).snapshots().listen((doc) {
        final dato = doc.data()?['foto'];
        notificador.value = dato is Blob ? dato.bytes : null;
      }, onError: (_) => notificador.value = null);
      return notificador;
    });
  }

  /// Guarda la foto del usuario. Devuelve `false` si quedó pendiente por falta de red.
  Future<bool> guardar(String uid, Uint8List jpeg) {
    if (jpeg.length > maxBytes) {
      throw const UrboExcepcion('La foto es demasiado grande. Prueba con otra imagen.');
    }
    return esperarEscritura(_ref(uid).set({'foto': Blob(jpeg), 'actualizado': FieldValue.serverTimestamp()}));
  }

  /// Quita la foto del usuario.
  Future<bool> quitar(String uid) => esperarEscritura(_ref(uid).delete());

  /// Cancela todas las suscripciones (al cerrar sesión).
  void limpiar() {
    for (final s in _suscripciones.values) {
      s.cancel();
    }
    _suscripciones.clear();
    for (final n in _fotos.values) {
      n.dispose();
    }
    _fotos.clear();
  }
}
