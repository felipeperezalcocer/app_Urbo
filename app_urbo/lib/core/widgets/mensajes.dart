import 'package:flutter/material.dart';

/// Llave para mostrar mensajes (SnackBar) desde cualquier parte de la app.
/// La app móvil y el panel web la asignan a su `MaterialApp`.
final mensajeroKey = GlobalKey<ScaffoldMessengerState>();

/// Muestra un mensaje breve en la parte inferior de la pantalla.
void mostrarMensaje(String texto, {String? accion, VoidCallback? alTocarAccion}) {
  final mensajero = mensajeroKey.currentState;
  if (mensajero == null) return;
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        // En pantallas anchas (panel web) el aviso no ocupa todo el ancho.
        width: MediaQuery.sizeOf(mensajero.context).width > 700 ? 480 : null,
        action: accion == null || alTocarAccion == null
            ? null
            : SnackBarAction(label: accion, textColor: Colors.white, onPressed: alTocarAccion),
      ),
    );
}
