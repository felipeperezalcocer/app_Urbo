import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/push_servicio.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/foto_perfil.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/pantalla_hoja.dart';
import 'aviso_privacidad_pantalla.dart';
import 'cambiar_contrasena_pantalla.dart';
import 'editar_perfil_pantalla.dart';

/// Perfil del vecino con sus números y configuración (boceto 13).
class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({super.key});

  @override
  State<PerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<PerfilPantalla> {
  late final _misReportes = ReportesServicio.instancia.deUsuario(Sesion.instancia.uid);

  /// Valor del interruptor mientras se guarda el cambio (respuesta inmediata).
  bool? _notificacionesLocal;

  Future<void> _cambiarNotificaciones(bool activas) async {
    setState(() => _notificacionesLocal = activas);
    try {
      await PushServicio.instancia.cambiarPreferencia(Sesion.instancia.uid, activas);
      mostrarMensaje(activas ? 'Notificaciones activadas.' : 'Notificaciones desactivadas.');
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _notificacionesLocal = !activas);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Mi perfil',
      // Se redibuja cuando cambia el perfil (por ejemplo, al editar el nombre).
      cuerpo: ListenableBuilder(
        listenable: Sesion.instancia,
        builder: (context, _) {
          final usuario = Sesion.instancia.usuario;
          if (usuario == null) return const SizedBox.shrink();
          final notificaciones = _notificacionesLocal ?? usuario.notificacionesActivas;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              FotoPerfilEditable(usuario: usuario),
              const SizedBox(height: 14),
              Text(
                usuario.nombreCompleto,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                usuario.correo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: UrboColores.textoSecundario),
              ),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFE6E6E6), borderRadius: BorderRadius.circular(11)),
                  child: Text(usuario.rol.nombre, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 20),
              StreamBuilder<List<Reporte>>(
                stream: _misReportes,
                builder: (_, s) => _MisNumeros(reportes: s.data),
              ),
              const SizedBox(height: 26),
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'Configuración',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: UrboColores.textoSecundario),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: UrboColores.borde),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _Opcion(
                      icono: Icons.edit_outlined,
                      texto: 'Editar datos personales',
                      alTocar: () => abrir(context, const EditarPerfilPantalla()),
                    ),
                    const _Divisor(),
                    _Opcion(
                      icono: Icons.lock_outline_rounded,
                      texto: 'Cambiar contraseña',
                      alTocar: () => abrir(context, const CambiarContrasenaPantalla()),
                    ),
                    const _Divisor(),
                    _Opcion(
                      icono: Icons.notifications_none_rounded,
                      texto: 'Notificaciones',
                      alTocar: () => _cambiarNotificaciones(!notificaciones),
                      extremo: Switch(value: notificaciones, onChanged: _cambiarNotificaciones),
                    ),
                    const _Divisor(),
                    _Opcion(
                      icono: Icons.description_outlined,
                      texto: 'Aviso de privacidad',
                      alTocar: () => abrir(context, const AvisoPrivacidadPantalla()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              BotonUrbo(
                texto: 'Cerrar sesión',
                icono: Icons.logout_rounded,
                tipo: TipoBoton.peligro,
                alPresionar: () => cerrarSesionConConfirmacion(context),
              ),
              const SizedBox(height: 28),
              const Text(
                versionApp,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: UrboColores.textoTenue),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tarjeta "Enviados · En curso · Resueltos" con los reportes del vecino.
class _MisNumeros extends StatelessWidget {
  const _MisNumeros({required this.reportes});

  final List<Reporte>? reportes;

  @override
  Widget build(BuildContext context) {
    final lista = reportes;
    String contar(bool Function(Reporte) condicion) => lista == null ? '—' : '${lista.where(condicion).length}';

    final datos = [
      (lista == null ? '—' : '${lista.length}', 'Enviados'),
      (contar((r) => r.estado != EstadoReporte.resuelto), 'En curso'),
      (contar((r) => r.estado == EstadoReporte.resuelto), 'Resueltos'),
    ];

    return Container(
      height: 76,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UrboColores.borde),
      ),
      child: Row(
        children: [
          for (var i = 0; i < datos.length; i++) ...[
            if (i > 0) Container(width: 1, height: 44, color: UrboColores.borde),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(datos[i].$1, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700, height: 1.1)),
                  const SizedBox(height: 4),
                  Text(datos[i].$2, style: const TextStyle(fontSize: 12, color: UrboColores.textoSecundario)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.icono, required this.texto, required this.alTocar, this.extremo});

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  /// Widget a la derecha; por defecto una flecha ">".
  final Widget? extremo;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: alTocar,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(icono, size: 20, color: UrboColores.negro),
            const SizedBox(width: 12),
            Expanded(
              child: Text(texto, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            extremo ?? const Icon(Icons.chevron_right_rounded, color: UrboColores.textoTenue),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _Divisor extends StatelessWidget {
  const _Divisor();

  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.only(left: 48, right: 16), child: Divider());
}
