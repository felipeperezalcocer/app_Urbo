import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/geocodificacion.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/geo.dart';
import '../../../core/widgets/controles.dart';
import '../../../core/widgets/mapa_ubicacion.dart';
import '../../navegacion.dart';
import '../../ubicacion_dispositivo.dart';
import '../../widgets/pantalla_hoja.dart';

/// Lo que devuelve el selector: el punto marcado y la dirección aproximada
/// de ese punto (si se pudo obtener).
typedef UbicacionElegida = ({Coordenadas punto, DireccionPartes? direccion});

/// Mapa a pantalla completa para marcar con el dedo el lugar exacto del problema.
class SelectorUbicacionPantalla extends StatefulWidget {
  const SelectorUbicacionPantalla({super.key, this.inicial});

  /// Punto ya marcado (al editar la ubicación).
  final Coordenadas? inicial;

  @override
  State<SelectorUbicacionPantalla> createState() => _SelectorUbicacionPantallaState();
}

class _SelectorUbicacionPantallaState extends State<SelectorUbicacionPantalla> {
  final _mapa = MapController();
  late Coordenadas? _punto = widget.inicial;
  DireccionPartes? _direccion;
  bool _buscandoDireccion = false;
  bool _localizando = false;

  /// Cuenta las consultas para ignorar respuestas viejas si el vecino toca
  /// varias veces seguidas.
  int _consulta = 0;

  @override
  void initState() {
    super.initState();
    // Si ya había un punto, se busca su dirección cuando la pantalla ya está dibujada.
    final inicial = widget.inicial;
    if (inicial != null) WidgetsBinding.instance.addPostFrameCallback((_) => _marcar(inicial, mover: false));
  }

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  /// Pone el pin en [punto] y busca la dirección aproximada de ese lugar.
  Future<void> _marcar(Coordenadas punto, {bool mover = true}) async {
    final consulta = ++_consulta;
    setState(() {
      _punto = punto;
      _direccion = null;
      _buscandoDireccion = true;
    });
    if (mover) _mapa.move(LatLng(punto.latitud, punto.longitud), 18);
    DireccionPartes? direccion;
    try {
      direccion = await Geocodificacion.instancia.direccionDe(punto);
    } catch (_) {
      // Sin internet o servicio no disponible: el punto sigue siendo válido.
    }
    if (!mounted || consulta != _consulta) return;
    setState(() {
      _direccion = direccion;
      _buscandoDireccion = false;
    });
  }

  Future<void> _usarMiUbicacion() async {
    setState(() => _localizando = true);
    try {
      await _marcar(await obtenerMiUbicacion());
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _localizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final punto = _punto;
    return PantallaHoja(
      titulo: 'Ubicación del problema',
      cuerpo: Stack(
        children: [
          Positioned.fill(
            child: MapaUbicacion(punto: punto, controlador: _mapa, alTocar: _marcar),
          ),
          // Indicación arriba del mapa.
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Material(
              color: Colors.white,
              elevation: 2,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.touch_app_outlined, size: 20, color: UrboColores.textoSecundario),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Toca el mapa justo donde está el problema. Puedes acercar con dos dedos.',
                        style: TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Botón "Mi ubicación".
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.small(
              heroTag: null,
              onPressed: _localizando ? null : _usarMiUbicacion,
              tooltip: 'Usar mi ubicación',
              backgroundColor: Colors.white,
              foregroundColor: UrboColores.negro,
              child: _localizando
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location_rounded),
            ),
          ),
        ],
      ),
      pie: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18, color: UrboColores.textoSecundario),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  punto == null
                      ? 'Aún no marcas el lugar'
                      : _buscandoDireccion
                      ? 'Buscando la dirección…'
                      : (_direccion?.enUnaLinea.isNotEmpty ?? false)
                      ? _direccion!.enUnaLinea
                      : 'Punto marcado: ${Geo.texto(punto)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BotonUrbo(
            texto: 'Usar esta ubicación',
            icono: Icons.check_rounded,
            alPresionar: punto == null
                ? null
                : () => Navigator.of(context).pop<UbicacionElegida>((punto: punto, direccion: _direccion)),
          ),
        ],
      ),
    );
  }
}
