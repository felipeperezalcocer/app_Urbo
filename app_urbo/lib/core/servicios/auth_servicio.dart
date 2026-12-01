import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../modelos/usuario.dart';
import '../utilidades/errores.dart';
import 'escritura.dart';

/// Operaciones de cuenta: iniciar sesión, registrarse, contraseña y perfil.
class AuthServicio {
  AuthServicio._();

  static final instancia = AuthServicio._();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _usuarios => FirebaseFirestore.instance.collection(Usuario.coleccion);

  /// `true` mientras se crea una cuenta nueva. La sesión lo consulta para no
  /// confundir "perfil aún no guardado" con "perfil inexistente".
  bool registroEnCurso = false;

  /// Tarea a ejecutar justo antes de cerrar sesión, mientras aún hay permisos
  /// (la app móvil la usa para quitar el token push de este teléfono).
  Future<void> Function()? antesDeCerrarSesion;

  /// Inicia sesión con correo y contraseña.
  Future<void> iniciarSesion(String correo, String contrasena) async {
    await _auth.signInWithEmailAndPassword(email: correo.trim(), password: contrasena);
  }

  /// Crea la cuenta en Firebase Auth y su perfil en Firestore con rol "vecino".
  /// Si el perfil no se puede guardar, borra la cuenta para no dejarla a medias.
  Future<void> registrar({
    required String nombre,
    required String apellidos,
    required String correo,
    required String contrasena,
  }) async {
    registroEnCurso = true;
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(email: correo.trim(), password: contrasena);
      final usuario = credencial.user!;
      try {
        await _usuarios
            .doc(usuario.uid)
            .set({
              'nombre': nombre.trim(),
              'apellidos': apellidos.trim(),
              'correo': correo.trim().toLowerCase(),
              'rol': RolUsuario.vecino.clave,
              'notificacionesActivas': true,
              'reportesEmitidos': 0,
              'fcmTokens': <String>[],
              'fechaRegistro': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        await usuario.delete();
        rethrow;
      }
      // El nombre visible en Auth es opcional; no se espera para no frenar el registro.
      usuario.updateDisplayName('${nombre.trim()} ${apellidos.trim()}').ignore();
    } finally {
      registroEnCurso = false;
    }
  }

  /// Envía el correo para restablecer la contraseña.
  Future<void> enviarRecuperacion(String correo) async {
    await _auth.setLanguageCode('es');
    await _auth.sendPasswordResetEmail(email: correo.trim());
  }

  /// Cierra la sesión (antes ejecuta [antesDeCerrarSesion], si existe).
  Future<void> cerrarSesion() async {
    await antesDeCerrarSesion?.call();
    await _auth.signOut();
  }

  /// Cambia la contraseña. Firebase exige confirmar la contraseña actual.
  Future<void> cambiarContrasena(String actual, String nueva) async {
    final usuario = _auth.currentUser;
    final correo = usuario?.email;
    if (usuario == null || correo == null) {
      throw const UrboExcepcion('Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    final credencial = EmailAuthProvider.credential(email: correo, password: actual);
    await usuario.reauthenticateWithCredential(credencial);
    await usuario.updatePassword(nueva);
  }

  /// Actualiza nombre y apellidos. Devuelve `false` si quedó pendiente de
  /// enviarse por falta de conexión.
  Future<bool> actualizarPerfil(String uid, String nombre, String apellidos) {
    _auth.currentUser?.updateDisplayName('${nombre.trim()} ${apellidos.trim()}').ignore();
    return esperarEscritura(_usuarios.doc(uid).update({'nombre': nombre.trim(), 'apellidos': apellidos.trim()}));
  }
}
