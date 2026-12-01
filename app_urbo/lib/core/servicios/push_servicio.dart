import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../modelos/usuario.dart';
import 'escritura.dart';

/// Notificaciones push (Firebase Cloud Messaging).
///
/// Guarda el token del teléfono en `usuarios/{uid}.fcmTokens` para que la
/// Cloud Function (carpeta `firebase/functions`) pueda enviarle avisos cuando
/// el comité cambie el estado de un reporte.
class PushServicio {
  PushServicio._();

  static final instancia = PushServicio._();

  /// Se llama cuando llega una notificación con la app abierta.
  /// La app la usa para mostrar un aviso en pantalla.
  void Function(String titulo, String mensaje, String? reporteId)? alRecibirEnPrimerPlano;

  /// Se llama cuando el usuario toca una notificación que trae un reporte.
  void Function(String reporteId)? alAbrirReporte;

  String? _uid;
  String? _token;
  StreamSubscription<String>? _subToken;
  StreamSubscription<RemoteMessage>? _subPrimerPlano;
  StreamSubscription<RemoteMessage>? _subAbiertas;

  DocumentReference<Map<String, dynamic>> _refUsuario(String uid) =>
      FirebaseFirestore.instance.collection(Usuario.coleccion).doc(uid);

  /// Pide permiso, registra el token del teléfono y empieza a escuchar mensajes.
  /// Si el dispositivo no soporta notificaciones, simplemente no hace nada.
  Future<void> activar(String uid) async {
    if (kIsWeb || _uid == uid) return;
    _uid = uid;
    final mensajeria = FirebaseMessaging.instance;

    _subPrimerPlano ??= FirebaseMessaging.onMessage.listen(_alRecibir);
    _subAbiertas ??= FirebaseMessaging.onMessageOpenedApp.listen(_alAbrir);

    try {
      final ajustes = await mensajeria.requestPermission();
      if (ajustes.authorizationStatus == AuthorizationStatus.denied) return;

      // Se usa el token de registro clásico (marcado como obsoleto en
      // firebase_messaging 17) porque es el que acepta `sendEachForMulticast`
      // del Admin SDK que usa la Cloud Function. La API nueva (register /
      // onRegistered) entrega un ID de instalación que requiere otro backend.
      // ignore: deprecated_member_use
      final token = await mensajeria.getToken();
      if (token != null) _guardarToken(uid, token);
      // ignore: deprecated_member_use
      _subToken = mensajeria.onTokenRefresh.listen((t) => _guardarToken(uid, t));

      // Si la app se abrió tocando una notificación estando cerrada.
      final inicial = await mensajeria.getInitialMessage();
      if (inicial != null) _alAbrir(inicial);
    } catch (e) {
      // Teléfonos sin servicios de Google o iOS sin APNs configurado:
      // la app sigue funcionando, solo sin push.
      debugPrint('Push no disponible: $e');
    }
  }

  /// Quita el token del perfil (al cerrar sesión o desactivar notificaciones)
  /// para que este teléfono deje de recibir avisos de esa cuenta.
  Future<void> desactivar() async {
    final uid = _uid;
    final token = _token;
    _uid = null;
    _token = null;
    await _subToken?.cancel();
    _subToken = null;
    if (kIsWeb || uid == null) return;
    try {
      if (token != null) {
        await _refUsuario(uid)
            .update({
              'fcmTokens': FieldValue.arrayRemove([token]),
            })
            .timeout(const Duration(seconds: 4));
      }
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('No se pudo quitar el token push: $e');
    }
  }

  /// Activa o desactiva las notificaciones push y guarda la preferencia.
  Future<void> cambiarPreferencia(String uid, bool activas) async {
    if (activas) {
      await activar(uid);
    } else {
      await desactivar();
    }
    await esperarEscritura(_refUsuario(uid).update({'notificacionesActivas': activas}));
  }

  /// Agrega el token al perfil sin esperar al servidor (funciona sin internet).
  void _guardarToken(String uid, String token) {
    _token = token;
    _refUsuario(uid)
        .update({
          'fcmTokens': FieldValue.arrayUnion([token]),
        })
        .catchError((Object e) => debugPrint('No se guardó el token push: $e'));
  }

  void _alRecibir(RemoteMessage mensaje) {
    final notificacion = mensaje.notification;
    if (notificacion == null) return;
    alRecibirEnPrimerPlano?.call(
      notificacion.title ?? 'URBO',
      notificacion.body ?? '',
      mensaje.data['reporteId'] as String?,
    );
  }

  void _alAbrir(RemoteMessage mensaje) {
    final reporteId = mensaje.data['reporteId'] as String?;
    if (reporteId != null && reporteId.isNotEmpty) alAbrirReporte?.call(reporteId);
  }
}
