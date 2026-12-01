import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../widgets/pantalla_hoja.dart';

/// Se muestra si Firebase no pudo iniciar (normalmente porque aún no se
/// ejecutó `flutterfire configure`). Evita que la app se cierre con un error.
class ConfiguracionPendientePantalla extends StatelessWidget {
  const ConfiguracionPendientePantalla({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'URBO',
      mostrarRegresar: false,
      cuerpo: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48, color: UrboColores.textoSecundario),
          const SizedBox(height: 16),
          const Text(
            'Falta conectar la app con Firebase',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text(
            'En la carpeta del proyecto ejecuta:\n\n'
            'dart pub global activate flutterfire_cli\n'
            'flutterfire configure\n\n'
            'y vuelve a abrir la app. Consulta el README para más detalles.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 16),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: UrboColores.textoTenue),
          ),
        ],
      ),
    );
  }
}
