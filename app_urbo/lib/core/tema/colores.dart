import 'package:flutter/material.dart';

import '../modelos/reporte.dart';

/// Paleta de colores de URBO, tomada directamente de los bocetos.
///
/// Cambiar un color aquí lo cambia en toda la app.
abstract final class UrboColores {
  // Base
  static const negro = Color(0xFF1C1C1C);
  static const fondo = Color(0xFFF5F5F5);
  static const blanco = Color(0xFFFFFFFF);
  static const borde = Color(0xFFE4E4E4);
  static const bordeSuave = Color(0xFFEFEFEF);
  static const grisAviso = Color(0xFFEDEDED);
  static const grisPestanas = Color(0xFFE9E9E9);
  static const deshabilitado = Color(0xFFBDBDBD);
  static const lineaFutura = Color(0xFFC9C9C9);

  // Textos
  static const textoSecundario = Color(0xFF6B6B6B);
  static const textoTenue = Color(0xFF9A9A9A);
  static const textoClaroSobreNegro = Color(0xFFCFCFCF);
  static const textoMenuSecundario = Color(0xFFA0A0A0);

  // Menú lateral
  static const menuActivo = Color(0xFF2E2E2E);
  static const menuDivisor = Color(0xFF333333);
  static const divisorOscuro = Color(0xFF3A3A3A);

  // Estados de los reportes
  static const pendiente = Color(0xFFFFD43B);
  static const enProceso = Color(0xFFFF9F1C);
  static const resuelto = Color(0xFF2DBE60);

  // Fondos y textos suaves asociados a cada estado
  static const pendienteSuave = Color(0xFFFFF6CC);
  static const pendienteTexto = Color(0xFF8A6D00);
  static const enProcesoSuave = Color(0xFFFFF1DD);
  static const enProcesoTexto = Color(0xFFA65F00);
  static const resueltoSuave = Color(0xFFE6F7EC);
  static const resueltoTexto = Color(0xFF1E7B43);

  // Acciones destructivas y alertas
  static const rojo = Color(0xFFD92D20);
  static const rojoSuave = Color(0xFFFDECEA);
  static const rojoMenu = Color(0xFFFF7B72);
  static const indicador = Color(0xFFFF5A4F);

  /// Color principal (relleno de la etiqueta) de un estado.
  static Color deEstado(EstadoReporte estado) => switch (estado) {
    EstadoReporte.pendiente => pendiente,
    EstadoReporte.enProceso => enProceso,
    EstadoReporte.resuelto => resuelto,
  };

  /// Color de fondo suave de un estado (para avisos y etiquetas secundarias).
  static Color suaveDeEstado(EstadoReporte estado) => switch (estado) {
    EstadoReporte.pendiente => pendienteSuave,
    EstadoReporte.enProceso => enProcesoSuave,
    EstadoReporte.resuelto => resueltoSuave,
  };

  /// Color de texto legible sobre [suaveDeEstado].
  static Color textoDeEstado(EstadoReporte estado) => switch (estado) {
    EstadoReporte.pendiente => pendienteTexto,
    EstadoReporte.enProceso => enProcesoTexto,
    EstadoReporte.resuelto => resueltoTexto,
  };
}
