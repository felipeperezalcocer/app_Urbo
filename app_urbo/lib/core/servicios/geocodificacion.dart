import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/reporte.dart';

/// Dirección separada en partes (lo que se llena en el formulario).
class DireccionPartes {
  const DireccionPartes({
    this.calle = '',
    this.numero = '',
    this.colonia = '',
    this.codigoPostal = '',
    this.municipio = '',
  });

  final String calle;
  final String numero;
  final String colonia;
  final String codigoPostal;
  final String municipio;

  /// "Calle Hidalgo #12, Centro, C.P. 86690, Cunduacán"
  String get enUnaLinea => Reporte.unirDireccion(
    calle: calle,
    numero: numero,
    colonia: colonia,
    codigoPostal: codigoPostal,
    municipio: municipio,
  );
}

/// Convierte direcciones en puntos del mapa y viceversa usando Nominatim,
/// el buscador gratuito de OpenStreetMap (no requiere clave ni tarjeta).
///
/// Política de uso de Nominatim: máximo 1 consulta por segundo y un
/// identificador de la app. La app solo consulta cuando el vecino toca
/// "Buscar en el mapa" o marca un punto, así que queda muy por debajo.
/// Si algún día el volumen crece mucho, conviene contratar un servicio propio.
class Geocodificacion {
  Geocodificacion._();

  static final instancia = Geocodificacion._();

  static const _servidor = 'nominatim.openstreetmap.org';
  static const _encabezados = {'User-Agent': 'URBO/1.0 (com.comunit.urbo)', 'Accept-Language': 'es'};
  static const _limite = Duration(seconds: 10);

  /// Busca en el mapa la dirección escrita. Devuelve `null` si no la encuentra.
  ///
  /// Primero intenta con la dirección completa; si no hay resultado, repite
  /// sin el número (OpenStreetMap no siempre tiene números de casa en México).
  Future<Coordenadas?> buscar(DireccionPartes d) async {
    final intentos = [
      '${d.calle} ${d.numero}, ${d.colonia}, ${d.codigoPostal} ${d.municipio}, México',
      '${d.calle}, ${d.colonia}, ${d.municipio}, México',
      '${d.calle}, ${d.municipio}, México',
    ];
    for (final consulta in intentos) {
      final resultado = await _consultar('/search', {
        'q': consulta.replaceAll(RegExp(r'\s+,'), ',').trim(),
        'format': 'jsonv2',
        'limit': '1',
        'countrycodes': 'mx',
      });
      if (resultado is List && resultado.isNotEmpty) {
        final r = resultado.first as Map<String, dynamic>;
        return (latitud: double.parse(r['lat'] as String), longitud: double.parse(r['lon'] as String));
      }
    }
    return null;
  }

  /// Obtiene la dirección aproximada de un punto del mapa.
  Future<DireccionPartes?> direccionDe(Coordenadas punto) async {
    final resultado = await _consultar('/reverse', {
      'lat': '${punto.latitud}',
      'lon': '${punto.longitud}',
      'format': 'jsonv2',
      'addressdetails': '1',
      'zoom': '18',
    });
    final a = resultado is Map<String, dynamic> ? resultado['address'] : null;
    if (a is! Map<String, dynamic>) return null;
    String primero(List<String> claves) =>
        claves.map((c) => a[c]).whereType<String>().firstWhere((v) => v.isNotEmpty, orElse: () => '');
    return DireccionPartes(
      calle: primero(['road', 'pedestrian', 'footway', 'path']),
      numero: primero(['house_number']),
      colonia: primero(['suburb', 'neighbourhood', 'quarter', 'hamlet', 'residential']),
      codigoPostal: primero(['postcode']),
      municipio: primero(['city', 'town', 'village', 'municipality', 'county']),
    );
  }

  Future<Object?> _consultar(String ruta, Map<String, String> parametros) async {
    final respuesta = await http.get(Uri.https(_servidor, ruta, parametros), headers: _encabezados).timeout(_limite);
    if (respuesta.statusCode != 200) return null;
    return jsonDecode(utf8.decode(respuesta.bodyBytes));
  }
}
