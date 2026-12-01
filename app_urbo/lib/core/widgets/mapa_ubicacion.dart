import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../modelos/reporte.dart';
import '../tema/colores.dart';
import '../utilidades/geo.dart';

/// Mapa de OpenStreetMap con un pin en [punto].
///
/// Lo usan la app (vista previa, selector de ubicación y detalle) y el panel
/// web (detalle del reporte). OpenStreetMap es gratuito y no requiere clave;
/// su licencia pide mostrar el crédito "© OpenStreetMap", que va en la esquina.
class MapaUbicacion extends StatelessWidget {
  const MapaUbicacion({
    super.key,
    required this.punto,
    this.controlador,
    this.alTocar,
    this.interactivo = true,
    this.zoom = 17,
  });

  /// Punto marcado; `null` muestra el mapa sin pin centrado en Cunduacán.
  final Coordenadas? punto;

  /// Permite mover la cámara desde fuera (ej. al buscar una dirección).
  final MapController? controlador;

  /// Se llama al tocar el mapa (para marcar un punto nuevo).
  final ValueChanged<Coordenadas>? alTocar;

  /// `false` para una vista previa fija (no se puede mover ni hacer zoom).
  final bool interactivo;
  final double zoom;

  static LatLng _aLatLng(Coordenadas c) => LatLng(c.latitud, c.longitud);

  @override
  Widget build(BuildContext context) {
    final centro = _aLatLng(punto ?? Geo.centroInicial);
    return FlutterMap(
      mapController: controlador,
      options: MapOptions(
        initialCenter: centro,
        initialZoom: punto == null ? 14 : zoom,
        minZoom: 4,
        maxZoom: 19,
        backgroundColor: UrboColores.grisAviso,
        interactionOptions: InteractionOptions(
          // Sin rotación: el norte siempre arriba, más fácil de leer.
          flags: interactivo ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
        ),
        onTap: alTocar == null ? null : (_, p) => alTocar!((latitud: p.latitude, longitud: p.longitude)),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          // Identifica la app ante OpenStreetMap (lo exige su política de uso).
          userAgentPackageName: 'com.comunit.urbo',
          maxZoom: 19,
        ),
        if (punto != null)
          MarkerLayer(
            markers: [
              Marker(
                point: _aLatLng(punto!),
                width: 44,
                height: 44,
                // La punta del pin queda justo sobre el punto.
                alignment: Alignment.topCenter,
                child: const Icon(
                  Icons.location_on,
                  size: 44,
                  color: UrboColores.rojo,
                  shadows: [Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))],
                ),
              ),
            ],
          ),
        const SimpleAttributionWidget(source: Text('OpenStreetMap', style: TextStyle(fontSize: 11))),
      ],
    );
  }
}
