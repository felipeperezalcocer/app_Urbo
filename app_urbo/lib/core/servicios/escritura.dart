import 'dart:async';

/// Espera a que el servidor confirme una escritura de Firestore.
///
/// Firestore guarda los cambios en el teléfono al instante, pero el `Future`
/// no termina hasta que el servidor los confirma; sin internet se quedaría
/// esperando para siempre. Esta función espera como máximo [limite]:
///
/// * `true`: el servidor confirmó el cambio.
/// * `false`: el servidor no respondió a tiempo, ya sea porque no hay internet
///   o porque la red es lenta (en 3G, con el mapa cargando, la confirmación
///   tardó más de 10 s: error 22 de las pruebas de red). El cambio quedó
///   guardado en el teléfono y Firestore lo enviará automáticamente; por eso
///   los mensajes dicen «Conexión lenta o sin internet» y no «Sin conexión».
///
/// Los errores reales (por ejemplo, permisos) se relanzan normalmente.
Future<bool> esperarEscritura(Future<void> escritura, {Duration limite = const Duration(seconds: 10)}) async {
  try {
    await escritura.timeout(limite);
    return true;
  } on TimeoutException {
    escritura.ignore();
    return false;
  }
}
