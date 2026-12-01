import 'package:flutter/material.dart';

import '../../core/modelos/usuario.dart';
import '../../core/servicios/auth_servicio.dart';
import '../../core/servicios/avatar_servicio.dart';
import '../../core/servicios/push_servicio.dart';
import '../../core/servicios/sesion.dart';
import '../../core/tema/colores.dart';
import '../navegacion.dart';
import '../../core/widgets/controles.dart';
import '../widgets/pantalla_hoja.dart';
import 'auth/login_pantalla.dart';
import 'inicio/inicio_pantalla.dart';
import 'reportes/detalle_reporte_pantalla.dart';
import 'sistema/carga_pantalla.dart';

/// Decide qué pantalla mostrar según el estado de la sesión:
/// carga → inicio de sesión → inicio de la app.
class InicioApp extends StatefulWidget {
  const InicioApp({super.key});

  @override
  State<InicioApp> createState() => _InicioAppState();
}

class _InicioAppState extends State<InicioApp> {
  final _sesion = Sesion.instancia;
  late EstadoSesion _estadoAnterior = _sesion.estado;

  @override
  void initState() {
    super.initState();
    _sesion.addListener(_alCambiarSesion);
    // Antes de cerrar sesión se quita el token push de este teléfono.
    AuthServicio.instancia.antesDeCerrarSesion = PushServicio.instancia.desactivar;
    _sesion.iniciar(
      ConfigSesion(
        rolPermitido: RolUsuario.vecino,
        avisoRolIncorrecto: '¿Eres del comité? Ingresa desde el panel web en tu computadora.',
        avisoSinPerfil: 'No encontramos el perfil de esta cuenta. Si eres del comité, ingresa desde el panel web.',
        escucharNotificaciones: true,
        alActivar: (usuario) {
          if (usuario.notificacionesActivas) PushServicio.instancia.activar(usuario.uid);
        },
      ),
    );
    _configurarPush();
  }

  @override
  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  /// Al entrar o salir de la sesión se cierran las pantallas abiertas
  /// (registro, perfil, etc.) para mostrar limpia la pantalla correspondiente.
  void _alCambiarSesion() {
    final estado = _sesion.estado;
    if (estado != _estadoAnterior) {
      _estadoAnterior = estado;
      navegadorKey.currentState?.popUntil((ruta) => ruta.isFirst);
      if (estado == EstadoSesion.sinSesion) AvatarServicio.instancia.limpiar();
      if (estado == EstadoSesion.sinSesion) {
        final aviso = _sesion.tomarAviso();
        if (aviso != null) mostrarMensaje(aviso);
      }
    }
    setState(() {});
  }

  /// Qué hacer cuando llega o se toca una notificación push.
  void _configurarPush() {
    final push = PushServicio.instancia;
    push.alAbrirReporte = (reporteId) {
      if (_sesion.estado != EstadoSesion.activa) return;
      navegadorKey.currentState?.push(MaterialPageRoute(builder: (_) => DetalleReportePantalla(reporteId: reporteId)));
    };
    push.alRecibirEnPrimerPlano = (titulo, mensaje, reporteId) {
      mostrarMensaje(
        mensaje.isEmpty ? titulo : '$titulo: $mensaje',
        accion: reporteId == null ? null : 'Ver',
        alTocarAccion: reporteId == null ? null : () => push.alAbrirReporte?.call(reporteId),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    return switch (_sesion.estado) {
      EstadoSesion.cargando => const CargaPantalla(),
      EstadoSesion.sinSesion => const LoginPantalla(),
      EstadoSesion.activa => const InicioPantalla(),
      EstadoSesion.problemaPerfil => _ProblemaPerfil(mensaje: _sesion.problema ?? ''),
    };
  }
}

/// Se muestra si la cuenta existe pero no tiene perfil de vecino.
class _ProblemaPerfil extends StatelessWidget {
  const _ProblemaPerfil({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'URBO',
      mostrarRegresar: false,
      cuerpo: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.person_off_outlined, size: 48, color: UrboColores.textoSecundario),
            const SizedBox(height: 16),
            const Text('No se pudo cargar tu perfil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.4, color: UrboColores.textoSecundario),
            ),
            const SizedBox(height: 24),
            BotonUrbo(
              texto: 'Cerrar sesión',
              tipo: TipoBoton.peligro,
              icono: Icons.logout_rounded,
              alPresionar: AuthServicio.instancia.cerrarSesion,
            ),
          ],
        ),
      ),
    );
  }
}
