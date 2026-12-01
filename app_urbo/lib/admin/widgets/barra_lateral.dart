import 'package:flutter/material.dart';

import '../../core/servicios/auth_servicio.dart';
import '../../core/servicios/sesion.dart';
import '../../core/tema/colores.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/estados.dart';
import '../../core/widgets/urbo_logo.dart';
import '../datos_panel.dart';

/// Secciones del panel, en el orden del menú.
enum SeccionPanel {
  reportes('Reportes', Icons.format_list_bulleted_rounded),
  duplicados('Duplicados', Icons.copy_rounded),
  usuarios('Usuarios y estadísticas', Icons.group_outlined),
  resumen('Resumen mensual', Icons.bar_chart_rounded);

  const SeccionPanel(this.nombre, this.icono);

  final String nombre;
  final IconData icono;
}

/// Menú lateral negro del panel (boceto W2).
class BarraLateral extends StatelessWidget {
  const BarraLateral({super.key, required this.seccion, required this.alElegir});

  final SeccionPanel seccion;
  final ValueChanged<SeccionPanel> alElegir;

  static const ancho = 248.0;

  /// Pide confirmación y cierra la sesión del administrador.
  Future<void> _cerrarSesion(BuildContext context) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Cerrar sesión?',
      mensaje: 'Tendrás que volver a ingresar tu correo y contraseña para usar el panel.',
      textoConfirmar: 'Cerrar sesión',
      icono: Icons.logout_rounded,
    );
    if (confirmado) await AuthServicio.instancia.cerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    final admin = Sesion.instancia.usuario;
    return Container(
      width: ancho,
      color: UrboColores.negro,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 30, 16, 0),
              child: Row(
                children: [
                  UrboLogo(tamano: 38),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'URBO',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                      Text('Panel del comité', style: TextStyle(color: Color(0xFF8A8A8A), fontSize: 11.5)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            for (final s in SeccionPanel.values)
              ListenableBuilder(
                listenable: DatosPanel.instancia,
                builder: (_, _) => _Opcion(
                  seccion: s,
                  activa: s == seccion,
                  contador: s == SeccionPanel.duplicados ? DatosPanel.instancia.duplicados.length : 0,
                  alTocar: () => alElegir(s),
                ),
              ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Divider(color: UrboColores.menuDivisor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 16, 16, 8),
              child: Row(
                children: [
                  Avatar(
                    uid: admin?.uid,
                    iniciales: admin?.iniciales ?? '?',
                    radio: 18,
                    fondo: UrboColores.divisorOscuro,
                    colorTexto: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          admin?.nombreCorto ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          admin == null || admin.colonia.isEmpty ? 'Administrador' : 'Administrador · ${admin.colonia}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF8A8A8A), fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: TextButton.icon(
                onPressed: () => _cerrarSesion(context),
                style: TextButton.styleFrom(foregroundColor: UrboColores.rojoMenu, padding: const EdgeInsets.all(12)),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Cerrar sesión', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.seccion, required this.activa, required this.contador, required this.alTocar});

  final SeccionPanel seccion;
  final bool activa;
  final int contador;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final color = activa ? Colors.white : UrboColores.deshabilitado;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Material(
        color: activa ? UrboColores.menuActivo : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: alTocar,
          borderRadius: BorderRadius.circular(10),
          hoverColor: Colors.white10,
          child: SizedBox(
            height: 46,
            child: Row(
              children: [
                const SizedBox(width: 16),
                Icon(seccion.icono, size: 20, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    seccion.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                ),
                if (contador > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: UrboColores.enProceso, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      '$contador',
                      style: const TextStyle(color: UrboColores.negro, fontSize: 11.5, fontWeight: FontWeight.w700),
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
