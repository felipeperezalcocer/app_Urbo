import 'package:flutter/material.dart';

import '../../core/servicios/auth_servicio.dart';
import '../../core/servicios/sesion.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../navegacion.dart';
import '../pantallas/notificaciones/notificaciones_pantalla.dart';
import '../pantallas/perfil/perfil_pantalla.dart';
import '../pantallas/reportes/mis_reportes_pantalla.dart';
import '../pantallas/reportes/nuevo_reporte_pantalla.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/estados.dart';

/// Versión que se muestra en el menú y en el perfil.
const versionApp = 'Urbo v1.0 · ComunIT';

/// Menú lateral de la pantalla de Inicio.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key});

  /// Cierra el menú y abre [pantalla].
  void _ir(BuildContext context, Widget pantalla) {
    Navigator.of(context).pop();
    abrir(context, pantalla);
  }

  @override
  Widget build(BuildContext context) {
    final usuario = Sesion.instancia.usuario;
    return Drawer(
      width: 290,
      backgroundColor: UrboColores.negro,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Datos del usuario
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 16, 20),
              child: Row(
                children: [
                  Avatar(
                    uid: usuario?.uid,
                    iniciales: usuario?.iniciales ?? '?',
                    radio: 30,
                    fondo: Colors.white,
                    colorTexto: UrboColores.negro,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          usuario?.nombreCorto ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          usuario?.correo ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: UrboColores.textoMenuSecundario, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: UrboColores.menuDivisor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            usuario?.rol.nombre ?? '',
                            style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _Separador(),
            const SizedBox(height: 16),
            _OpcionMenu(
              icono: Icons.home_outlined,
              texto: 'Inicio',
              activa: true,
              alTocar: () => Navigator.of(context).pop(),
            ),
            _OpcionMenu(
              icono: Icons.format_list_bulleted_rounded,
              texto: 'Mis reportes',
              alTocar: () => _ir(context, const MisReportesPantalla()),
            ),
            _OpcionMenu(
              icono: Icons.add_box_outlined,
              texto: 'Nuevo reporte',
              alTocar: () => _ir(context, const NuevoReportePantalla()),
            ),
            ValueListenableBuilder<int>(
              valueListenable: Sesion.instancia.noLeidas,
              builder: (_, noLeidas, _) => _OpcionMenu(
                icono: Icons.notifications_none_rounded,
                texto: 'Notificaciones',
                contador: noLeidas,
                alTocar: () => _ir(context, const NotificacionesPantalla()),
              ),
            ),
            _OpcionMenu(
              icono: Icons.person_outline_rounded,
              texto: 'Mi perfil',
              alTocar: () => _ir(context, const PerfilPantalla()),
            ),
            const Spacer(),
            const _Separador(),
            const SizedBox(height: 8),
            _OpcionMenu(
              icono: Icons.logout_rounded,
              texto: 'Cerrar sesión',
              color: UrboColores.rojoMenu,
              alTocar: () => cerrarSesionConConfirmacion(context),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 8, 16, 16),
              child: Text(versionApp, style: TextStyle(color: UrboColores.textoSecundario, fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pregunta antes de cerrar sesión y la cierra si el usuario confirma.
/// Al cerrarse, la app regresa sola a la pantalla de inicio de sesión.
Future<void> cerrarSesionConConfirmacion(BuildContext context) async {
  final confirmado = await confirmar(
    context,
    titulo: '¿Cerrar sesión?',
    mensaje: 'Tendrás que volver a ingresar tu correo y contraseña para usar URBO.',
    textoConfirmar: 'Cerrar sesión',
    icono: Icons.logout_rounded,
  );
  if (!confirmado) return;
  try {
    await AuthServicio.instancia.cerrarSesion();
  } catch (e) {
    mostrarMensaje(mensajeDeError(e));
  }
}

class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 20),
    child: Divider(color: UrboColores.menuDivisor),
  );
}

class _OpcionMenu extends StatelessWidget {
  const _OpcionMenu({
    required this.icono,
    required this.texto,
    required this.alTocar,
    this.activa = false,
    this.contador = 0,
    this.color = Colors.white,
  });

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;
  final bool activa;
  final int contador;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: activa ? UrboColores.menuActivo : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: alTocar,
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.white12,
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                const SizedBox(width: 16),
                Icon(icono, color: color, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    texto,
                    style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                if (contador > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: UrboColores.indicador, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      contador > 99 ? '99+' : '$contador',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(width: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
