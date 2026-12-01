import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// Convierte cualquier error (de Firebase o de la app) en un mensaje claro
/// en español para mostrar al usuario.
String mensajeDeError(Object error) {
  if (error is FirebaseAuthException) return _errorAuth(error.code);
  if (error is FirebaseException) return _errorFirestore(error.code);
  if (error is TimeoutException) {
    return 'La conexión está tardando demasiado. Revisa tu internet e inténtalo de nuevo.';
  }
  if (error is UrboExcepcion) return error.mensaje;
  return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
}

/// Error controlado de la app con un mensaje listo para mostrarse.
class UrboExcepcion implements Exception {
  const UrboExcepcion(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

String _errorAuth(String codigo) => switch (codigo) {
  'invalid-email' => 'El correo no es válido.',
  'user-disabled' => 'Esta cuenta fue deshabilitada. Contacta al comité.',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' ||
  'INVALID_LOGIN_CREDENTIALS' => 'Correo o contraseña incorrectos.',
  'email-already-in-use' => 'Ya existe una cuenta con este correo.',
  'weak-password' => 'La contraseña es muy débil. Usa al menos 8 caracteres.',
  'too-many-requests' => 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
  'network-request-failed' => 'Sin conexión a internet. Revisa tu red.',
  'requires-recent-login' => 'Por seguridad, vuelve a iniciar sesión e inténtalo de nuevo.',
  'operation-not-allowed' => 'El inicio con correo no está habilitado en Firebase.',
  _ => 'No se pudo completar la operación ($codigo).',
};

String _errorFirestore(String codigo) => switch (codigo) {
  'permission-denied' => 'No tienes permiso para realizar esta acción.',
  'unavailable' => 'El servicio no está disponible. Revisa tu conexión.',
  'not-found' => 'La información ya no existe.',
  'deadline-exceeded' => 'La conexión está tardando demasiado. Inténtalo de nuevo.',
  'failed-precondition' => 'Falta configurar un índice en Firestore. Revisa el README.',
  _ => 'No se pudo completar la operación ($codigo).',
};
