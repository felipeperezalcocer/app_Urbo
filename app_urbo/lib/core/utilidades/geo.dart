import 'dart:math' as math;

import '../modelos/reporte.dart';

/// Utilidades de ubicación.
abstract final class Geo {
  /// Centro de Cunduacán, Tabasco: punto inicial del mapa si no hay otro.
  static const Coordenadas centroInicial = (latitud: 18.0656, longitud: -93.1736);

  /// Municipio que se propone por defecto en un reporte nuevo.
  static const municipioInicial = 'Cunduacán';

  /// Distancia en metros entre dos puntos (fórmula del haversine).
  static double distanciaMetros(Coordenadas a, Coordenadas b) {
    const radioTierra = 6371000.0;
    double rad(double grados) => grados * math.pi / 180;
    final dLat = rad(b.latitud - a.latitud);
    final dLng = rad(b.longitud - a.longitud);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitud)) * math.cos(rad(b.latitud)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * radioTierra * math.asin(math.sqrt(h));
  }

  /// "18.06512, -93.17321" (5 decimales ≈ 1 metro de precisión).
  static String texto(Coordenadas c) => '${c.latitud.toStringAsFixed(5)}, ${c.longitud.toStringAsFixed(5)}';

  /// Enlace para abrir el punto en Google Maps (navegador o app).
  static String enlaceGoogleMaps(Coordenadas c) =>
      'https://www.google.com/maps/search/?api=1&query=${c.latitud},${c.longitud}';
}
