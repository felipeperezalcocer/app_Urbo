import 'package:geolocator/geolocator.dart';

import '../core/modelos/reporte.dart';
import '../core/utilidades/errores.dart';

/// Obtiene la ubicación actual del teléfono (GPS).
///
/// Solo se usa cuando el vecino toca "Usar mi ubicación": la app no rastrea
/// la ubicación en segundo plano. Lanza [UrboExcepcion] con un mensaje claro
/// si el GPS está apagado o el permiso fue negado.
Future<Coordenadas> obtenerMiUbicacion() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const UrboExcepcion('Activa la ubicación (GPS) de tu teléfono e inténtalo de nuevo.');
  }
  var permiso = await Geolocator.checkPermission();
  if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
  if (permiso == LocationPermission.denied) {
    throw const UrboExcepcion('Sin permiso de ubicación. También puedes marcar el lugar tocando el mapa.');
  }
  if (permiso == LocationPermission.deniedForever) {
    throw const UrboExcepcion(
      'El permiso de ubicación está bloqueado. Actívalo en Ajustes del teléfono o marca el lugar en el mapa.',
    );
  }
  final posicion = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
  );
  return (latitud: posicion.latitude, longitud: posicion.longitude);
}
