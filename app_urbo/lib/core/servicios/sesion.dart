import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../modelos/usuario.dart';
import '../utilidades/errores.dart';
import 'auth_servicio.dart';
import 'notificaciones_servicio.dart';

/// Situaciones posibles de la sesión; cada una muestra una pantalla distinta.
enum EstadoSesion {
  /// Revisando si hay sesión guardada o cargando el perfil.
  cargando,

  /// Nadie ha iniciado sesión.
  sinSesion,

  /// Usuario con el rol permitido, con sesión y perfil cargado.
  activa,

  /// Hay sesión pero el perfil no existe o no se pudo leer.
  problemaPerfil,
}

/// Reglas de acceso de cada aplicación: la app móvil solo admite vecinos y
/// el panel web solo administradores.
class ConfigSesion {
  const ConfigSesion({
    required this.rolPermitido,
    required this.avisoRolIncorrecto,
    required this.avisoSinPerfil,
    this.escucharNotificaciones = false,
    this.alActivar,
  });

  /// Único rol que puede usar esta aplicación.
  final RolUsuario rolPermitido;

  /// Mensaje para la pantalla de inicio de sesión cuando entra otro rol.
  final String avisoRolIncorrecto;

  /// Mensaje cuando la cuenta existe pero no tiene perfil en Firestore.
  final String avisoSinPerfil;

  /// Si se debe contar en vivo las notificaciones sin leer (solo app móvil).
  final bool escucharNotificaciones;

  /// Se llama una vez cuando la sesión queda activa (ej. activar push).
  final void Function(Usuario usuario)? alActivar;
}

/// Estado global de la sesión: quién está conectado y su perfil.
///
/// Escucha a Firebase Auth y al documento `usuarios/{uid}` para que cualquier
/// cambio (por ejemplo, editar el nombre) se refleje en toda la app.
class Sesion extends ChangeNotifier {
  Sesion._();

  static final instancia = Sesion._();

  EstadoSesion estado = EstadoSesion.cargando;

  /// Perfil del usuario conectado (solo disponible si [estado] es activa).
  Usuario? usuario;

  /// Mensaje que explica un [EstadoSesion.problemaPerfil].
  String? problema;

  /// Aviso para mostrar en la pantalla de inicio de sesión (por ejemplo,
  /// cuando un administrador intenta entrar a la app móvil o un vecino al panel).
  String? aviso;

  /// Notificaciones sin leer. Una sola suscripción compartida por toda la app.
  final noLeidas = ValueNotifier<int>(0);

  StreamSubscription<User?>? _subAuth;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subPerfil;
  StreamSubscription<int>? _subNoLeidas;
  String? _uid;
  late ConfigSesion _config;

  /// UID del usuario conectado; lanza un error si no hay sesión.
  String get uid => usuario?.uid ?? (throw const UrboExcepcion('No hay sesión activa.'));

  /// Empieza a escuchar los cambios de sesión con las reglas de [config].
  /// Se llama una vez al abrir la app o el panel.
  void iniciar(ConfigSesion config) {
    _config = config;
    _subAuth ??= FirebaseAuth.instance.authStateChanges().listen(_alCambiarAuth);
  }

  /// Toma (y borra) el aviso pendiente para mostrarlo una sola vez.
  String? tomarAviso() {
    final texto = aviso;
    aviso = null;
    return texto;
  }

  void _alCambiarAuth(User? cuenta) {
    if (cuenta != null && cuenta.uid == _uid) return;
    _detenerSuscripcionesDeUsuario();
    _uid = cuenta?.uid;

    if (cuenta == null) {
      usuario = null;
      _cambiar(EstadoSesion.sinSesion);
      return;
    }

    _cambiar(EstadoSesion.cargando);
    _subPerfil = FirebaseFirestore.instance
        .collection(Usuario.coleccion)
        .doc(cuenta.uid)
        .snapshots()
        .listen(
          _alCambiarPerfil,
          onError: (Object e) {
            problema = mensajeDeError(e);
            _cambiar(EstadoSesion.problemaPerfil);
          },
        );
  }

  void _alCambiarPerfil(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) {
      // Durante el registro el perfil todavía se está guardando; y sin
      // internet el caché puede no tenerlo aún. En ambos casos se espera.
      if (AuthServicio.instancia.registroEnCurso || doc.metadata.isFromCache) return;
      problema = _config.avisoSinPerfil;
      _cambiar(EstadoSesion.problemaPerfil);
      return;
    }

    final perfil = Usuario.desdeFirestore(doc);

    // Cada aplicación admite un solo rol (vecinos → app, comité → panel web).
    if (perfil.rol != _config.rolPermitido) {
      aviso = _config.avisoRolIncorrecto;
      AuthServicio.instancia.cerrarSesion();
      return;
    }

    final yaEstabaActiva = estado == EstadoSesion.activa;
    usuario = perfil;
    _cambiar(EstadoSesion.activa, forzar: true);

    if (!yaEstabaActiva) {
      if (_config.escucharNotificaciones) {
        _subNoLeidas = NotificacionesServicio.instancia
            .noLeidas(perfil.uid)
            .listen((n) => noLeidas.value = n, onError: (_) {});
      }
      _config.alActivar?.call(perfil);
    }
  }

  void _detenerSuscripcionesDeUsuario() {
    _subPerfil?.cancel();
    _subPerfil = null;
    _subNoLeidas?.cancel();
    _subNoLeidas = null;
    noLeidas.value = 0;
  }

  /// Cambia el estado y avisa a quien escuche (solo si realmente cambió,
  /// salvo que [forzar] sea `true`, como cuando se actualiza el perfil).
  void _cambiar(EstadoSesion nuevo, {bool forzar = false}) {
    if (estado == nuevo && !forzar) return;
    estado = nuevo;
    notifyListeners();
  }
}
