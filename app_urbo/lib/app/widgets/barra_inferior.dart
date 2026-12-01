import 'package:flutter/material.dart';

import '../../core/servicios/sesion.dart';
import '../../core/tema/colores.dart';
import '../../core/tema/iconos.dart';
import '../navegacion.dart';
import '../pantallas/notificaciones/notificaciones_pantalla.dart';
import '../pantallas/perfil/perfil_pantalla.dart';
import '../pantallas/reportes/mis_reportes_pantalla.dart';

/// Barra de menú inferior de Inicio, negra como el logo de URBO.
///
/// Tiene un hueco al centro donde se acomoda el botón "+" (Nuevo reporte).
class BarraInferior extends StatelessWidget {
  const BarraInferior({super.key});

  @override
  Widget build(BuildContext context) {
    // Limita el tamaño de letra del sistema para que los nombres quepan completos.
    return MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: _barra(context));
  }

  Widget _barra(BuildContext context) {
    return BottomAppBar(
      color: UrboColores.negro,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
      notchMargin: 7,
      child: Row(
        children: [
          const _OpcionBarra(icono: Icons.home_rounded, archivo: UrboIconos.inicio, texto: 'Inicio', activa: true),
          _OpcionBarra(
            icono: Icons.format_list_bulleted_rounded,
            archivo: UrboIconos.misReportes,
            texto: 'Mis reportes',
            alTocar: () => abrir(context, const MisReportesPantalla()),
          ),
          // Espacio para el botón flotante "+".
          const SizedBox(width: 76),
          ValueListenableBuilder<int>(
            valueListenable: Sesion.instancia.noLeidas,
            builder: (_, noLeidas, _) => _OpcionBarra(
              icono: Icons.notifications_none_rounded,
              archivo: UrboIconos.avisos,
              texto: 'Avisos',
              contador: noLeidas,
              alTocar: () => abrir(context, const NotificacionesPantalla()),
            ),
          ),
          _OpcionBarra(
            icono: Icons.person_outline_rounded,
            archivo: UrboIconos.perfil,
            texto: 'Perfil',
            alTocar: () => abrir(context, const PerfilPantalla()),
          ),
        ],
      ),
    );
  }
}

/// Una opción de la barra: icono con su nombre debajo.
/// La opción activa va en blanco; las demás en gris claro.
class _OpcionBarra extends StatelessWidget {
  const _OpcionBarra({
    required this.icono,
    required this.archivo,
    required this.texto,
    this.alTocar,
    this.activa = false,
    this.contador = 0,
  });

  /// Icono de respaldo si falta el [archivo].
  final IconData icono;

  /// PNG de `assets/iconos/` (ver [UrboIconos]).
  final String archivo;
  final String texto;
  final VoidCallback? alTocar;
  final bool activa;

  /// Avisos sin leer; si es mayor que 0 se muestra un punto rojo.
  final int contador;

  @override
  Widget build(BuildContext context) {
    final color = activa ? Colors.white : UrboColores.textoMenuSecundario;
    return Expanded(
      child: Semantics(
        button: true,
        selected: activa,
        child: InkResponse(
          onTap: alTocar ?? () {},
          radius: 34,
          highlightColor: Colors.transparent,
          splashColor: Colors.white12,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(
                isLabelVisible: contador > 0,
                smallSize: 9,
                backgroundColor: UrboColores.indicador,
                child: IconoArchivo(
                  ruta: archivo,
                  tamano: 25,
                  color: color,
                  respaldo: Icon(icono, color: color, size: 25),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 11, fontWeight: activa ? FontWeight.w700 : FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
