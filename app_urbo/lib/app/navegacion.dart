import 'package:flutter/material.dart';

// Los mensajes (SnackBar) se comparten con el panel web.
export '../core/widgets/mensajes.dart';

/// Llave del navegador principal: permite navegar desde fuera de los widgets
/// (por ejemplo, al tocar una notificación push).
final navegadorKey = GlobalKey<NavigatorState>();

/// Abre una pantalla nueva encima de la actual.
Future<T?> abrir<T>(BuildContext context, Widget pantalla) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => pantalla));

/// Reemplaza la pantalla actual por otra (la anterior no queda en el historial).
Future<T?> reemplazar<T>(BuildContext context, Widget pantalla) =>
    Navigator.of(context).pushReplacement<T, void>(MaterialPageRoute(builder: (_) => pantalla));

/// Regresa hasta la pantalla de inicio.
void volverAlInicio(BuildContext context) => Navigator.of(context).popUntil((ruta) => ruta.isFirst);
