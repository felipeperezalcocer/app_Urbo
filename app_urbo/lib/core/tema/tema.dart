import 'package:flutter/material.dart';

import 'colores.dart';

/// Tema global de la app.
///
/// Usa la fuente del sistema (Roboto en Android, SF en iOS) para no agregar
/// archivos de fuentes y mantener la app ligera.
abstract final class UrboTema {
  static ThemeData get claro {
    final bordeBase = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: UrboColores.borde),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: UrboColores.fondo,
      colorScheme: const ColorScheme.light(
        primary: UrboColores.negro,
        onPrimary: UrboColores.blanco,
        secondary: UrboColores.negro,
        onSecondary: UrboColores.blanco,
        surface: UrboColores.blanco,
        onSurface: UrboColores.negro,
        error: UrboColores.rojo,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: UrboColores.negro,
        selectionColor: Color(0x331C1C1C),
        selectionHandleColor: UrboColores.negro,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: UrboColores.blanco,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: UrboColores.textoTenue, fontSize: 14),
        border: bordeBase,
        enabledBorder: bordeBase,
        disabledBorder: bordeBase,
        focusedBorder: bordeBase.copyWith(borderSide: const BorderSide(color: UrboColores.negro, width: 1.6)),
        errorBorder: bordeBase.copyWith(borderSide: const BorderSide(color: UrboColores.rojo)),
        focusedErrorBorder: bordeBase.copyWith(borderSide: const BorderSide(color: UrboColores.rojo, width: 1.6)),
        errorStyle: const TextStyle(color: UrboColores.rojo, fontSize: 12),
        prefixIconColor: UrboColores.textoTenue,
        suffixIconColor: UrboColores.textoTenue,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: UrboColores.negro,
        contentTextStyle: const TextStyle(color: UrboColores.blanco, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(UrboColores.blanco),
        trackColor: WidgetStateProperty.resolveWith(
          (estados) => estados.contains(WidgetState.selected) ? UrboColores.negro : UrboColores.deshabilitado,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: UrboColores.negro),
      dividerTheme: const DividerThemeData(color: UrboColores.borde, thickness: 1, space: 1),
      splashFactory: InkRipple.splashFactory,
    );
  }
}
