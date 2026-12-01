import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tema/colores.dart';
import 'controles.dart';

/// Indicador de carga centrado.
class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(strokeWidth: 2.6)),
  );
}

/// Mensaje para listas vacías o errores, con acción opcional.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.mensaje,
    this.accion,
    this.alTocarAccion,
  });

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final String? accion;
  final VoidCallback? alTocarAccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: UrboColores.grisAviso, shape: BoxShape.circle),
            child: Icon(icono, size: 30, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 16),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: UrboColores.negro),
          ),
          if (mensaje != null) ...[
            const SizedBox(height: 6),
            Text(
              mensaje!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.4, color: UrboColores.textoSecundario),
            ),
          ],
          if (accion != null && alTocarAccion != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: 220,
              child: BotonUrbo(texto: accion!, alPresionar: alTocarAccion, tipo: TipoBoton.contorno, alto: 46),
            ),
          ],
        ],
      ),
    );
  }
}

/// Diálogo de confirmación con el estilo del boceto "Eliminar reporte".
///
/// Devuelve `true` si el usuario confirma.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String textoConfirmar,
  IconData icono = Icons.delete_outline_rounded,
  bool peligroso = true,
}) async {
  final resultado = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (contexto) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      // En pantallas anchas (panel web) el diálogo no se estira más de 380 px.
      insetPadding: EdgeInsets.symmetric(horizontal: math.max(32, (MediaQuery.sizeOf(contexto).width - 380) / 2)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: peligroso ? UrboColores.rojoSuave : UrboColores.grisAviso,
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: peligroso ? UrboColores.rojo : UrboColores.negro, size: 26),
            ),
            const SizedBox(height: 16),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: UrboColores.negro),
            ),
            const SizedBox(height: 10),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, height: 1.45, color: UrboColores.textoSecundario),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: BotonUrbo(
                    texto: 'Cancelar',
                    tipo: TipoBoton.contorno,
                    alto: 46,
                    alPresionar: () => Navigator.of(contexto).pop(false),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: BotonUrbo(
                    texto: textoConfirmar,
                    tipo: peligroso ? TipoBoton.peligroSolido : TipoBoton.principal,
                    alto: 46,
                    alPresionar: () => Navigator.of(contexto).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return resultado ?? false;
}
