import 'dart:math' as math;

import '../modelos/reporte.dart';
import '../utilidades/geo.dart';
import '../utilidades/texto.dart';

/// Un reporte que parece repetir a otro anterior.
class PosibleDuplicado {
  const PosibleDuplicado({
    required this.reporte,
    required this.original,
    required this.similitud,
    this.distanciaMetros,
  });

  /// El reporte más nuevo (el que probablemente sobra).
  final Reporte reporte;

  /// El reporte anterior al que se parece.
  final Reporte original;

  /// Qué tanto se parecen, de 0 a 1.
  final double similitud;

  /// Distancia entre los dos puntos del mapa (`null` si alguno no tiene ubicación).
  final double? distanciaMetros;
}

/// Detecta reportes que probablemente describen el mismo problema.
///
/// Dos reportes se consideran posibles duplicados si:
/// * son de la misma categoría (y, en "Otra", con el mismo nombre),
/// * el nuevo se creó como máximo [ventana] días después del original,
/// * y además:
///   - si ambos tienen punto en el mapa: están a menos de [radioMismoLugar]
///     metros, o a menos de [radioMaximo] y su texto se parece;
///   - si alguno no tiene punto (reportes antiguos): comparten al menos 2
///     palabras importantes del título y la calle y su similitud (índice de
///     Jaccard) es de al menos [umbral].
///
/// Se ignoran los reportes archivados, los ya resueltos (no hace falta
/// depurarlos) y los que el comité marcó como "No es duplicado".
/// Devuelve un mapa `id del reporte → duplicado`.
Map<String, PosibleDuplicado> detectarDuplicados(
  Iterable<Reporte> reportes, {
  double umbral = 0.5,
  int ventana = 30,
  double radioMismoLugar = 75,
  double radioMaximo = 300,
  // Solo para pruebas: false compara contra todos (método anterior, más lento).
  bool porZonas = true,
}) {
  final candidatos = reportes.where((r) => !r.archivado).toList()
    ..sort((a, b) => a.fechaCreacion.compareTo(b.fechaCreacion));
  final palabras = {for (final r in candidatos) r.id: _palabrasClave(r)};
  final resultado = <String, PosibleDuplicado>{};

  // Índice por zonas (error 21 de las pruebas de carga): antes cada reporte se
  // comparaba con TODOS los de la ventana; con 2000 reportes eso tardaba
  // ~0.4 s y el panel se congelaba al recibir muchos reportes seguidos.
  // Ahora el mapa se divide en cuadros de [radioMaximo] metros y cada reporte
  // con ubicación solo se compara con los de su cuadro y los 8 vecinos (lo
  // que esté más lejos se descartaba de todos modos). Los reportes antiguos
  // sin ubicación se siguen comparando con todos. El resultado es idéntico.
  final zonas = _IndiceZonas(radioMaximo * 1.1); // 10 % de margen por la curvatura de la Tierra
  final sinUbicacion = <int>[];
  for (var k = 0; k < candidatos.length; k++) {
    final punto = candidatos[k].ubicacion;
    punto == null ? sinUbicacion.add(k) : zonas.agregar(punto, k);
  }

  for (var i = 0; i < candidatos.length; i++) {
    final nuevo = candidatos[i];
    if (nuevo.noDuplicado || nuevo.estado == EstadoReporte.resuelto) continue;
    final palabrasNuevo = palabras[nuevo.id]!;
    final limite = nuevo.fechaCreacion.subtract(Duration(days: ventana));
    PosibleDuplicado? mejor;

    // Anteriores que pueden ser el original, del más reciente al más antiguo
    // (el mismo orden que el recorrido completo, para desempatar igual).
    final punto = nuevo.ubicacion;
    final anteriores = punto == null || !porZonas
        ? [for (var j = i - 1; j >= 0; j--) j]
        : ([...zonas.cercanos(punto), ...sinUbicacion].where((j) => j < i).toList()..sort((a, b) => b - a));

    for (final j in anteriores) {
      final original = candidatos[j];
      if (original.fechaCreacion.isBefore(limite)) break; // fuera de la ventana de tiempo
      if (!_mismaCategoria(nuevo, original)) continue;
      // Parecido del texto (índice de Jaccard). Se calcula solo si hace falta,
      // porque es la parte más costosa de la comparación.
      final palabrasOriginal = palabras[original.id]!;
      int comunes() => palabrasNuevo.where(palabrasOriginal.contains).length;
      double textual(int enComun) {
        final union = palabrasNuevo.length + palabrasOriginal.length - enComun;
        return union == 0 ? 0.0 : enComun / union;
      }

      final a = nuevo.ubicacion;
      final b = original.ubicacion;
      double? distancia;
      double similitud;
      if (a != null && b != null) {
        distancia = Geo.distanciaMetros(a, b);
        if (distancia > radioMaximo) continue; // lejos: aunque el texto se parezca, es otro lugar
        // Muy cerca cuenta como mismo lugar (90–100 %); más lejos depende del texto.
        similitud = distancia <= radioMismoLugar ? 1 - distancia / radioMismoLugar * 0.1 : textual(comunes());
      } else {
        final enComun = comunes();
        if (enComun < 2) continue;
        similitud = textual(enComun);
      }
      if (similitud >= umbral && similitud > (mejor?.similitud ?? 0)) {
        mejor = PosibleDuplicado(reporte: nuevo, original: original, similitud: similitud, distanciaMetros: distancia);
      }
    }
    if (mejor != null) resultado[nuevo.id] = mejor;
  }
  return resultado;
}

/// Divide el mapa en cuadros de [lado] metros para encontrar rápido los
/// reportes cercanos a un punto.
class _IndiceZonas {
  _IndiceZonas(double lado) : _gradosLat = lado / 111320;

  /// Alto de un cuadro en grados de latitud (1° ≈ 111.32 km).
  final double _gradosLat;
  final _cuadros = <(int, int), List<int>>{};

  /// Ancho del cuadro en grados de longitud; se calcula con la latitud de la
  /// colonia (los grados de longitud se acortan lejos del ecuador).
  double? _gradosLng;

  (int, int) _cuadro(Coordenadas p) {
    _gradosLng ??= _gradosLat / math.cos(p.latitud * math.pi / 180).abs().clamp(0.01, 1);
    return ((p.latitud / _gradosLat).floor(), (p.longitud / _gradosLng!).floor());
  }

  void agregar(Coordenadas p, int indice) => _cuadros.putIfAbsent(_cuadro(p), () => []).add(indice);

  /// Índices de los reportes en el cuadro del punto y en los 8 de alrededor:
  /// incluye a todos los que están a menos de un lado de distancia.
  Iterable<int> cercanos(Coordenadas p) sync* {
    final (fila, columna) = _cuadro(p);
    for (var df = -1; df <= 1; df++) {
      for (var dc = -1; dc <= 1; dc++) {
        yield* _cuadros[(fila + df, columna + dc)] ?? const <int>[];
      }
    }
  }
}

bool _mismaCategoria(Reporte a, Reporte b) =>
    a.categoria == b.categoria &&
    (a.categoria != CategoriaReporte.otra ||
        Texto.normalizar(a.nombreCategoria) == Texto.normalizar(b.nombreCategoria));

/// Palabras que no ayudan a distinguir un lugar de otro: artículos,
/// preposiciones, tipos de vialidad y palabras propias de cada categoría
/// (ya se exige que la categoría coincida, así que no deben sumar parecido).
const _palabrasVacias = {
  // Artículos y preposiciones
  'a', 'al', 'con', 'de', 'del', 'el', 'en', 'entre', 'la', 'las', 'lo', 'los', 'para', 'por', 'que', 'se',
  'sin', 'su', 'un', 'una', 'y', 'hay', 'esta', 'muy',
  // Referencias genéricas de dirección
  'calle', 'av', 'avenida', 'col', 'colonia', 'pob', 'poblado', 'fracc', 'esq', 'esquina', 'frente', 'junto',
  'cerca', 'lado', 'numero', 'num', 'sn', 'casa',
  // Palabras de las categorías y genéricas de un reporte
  'bache', 'baches', 'hoyo', 'hoyos', 'poste', 'postes', 'luz', 'luminaria', 'luminarias', 'alumbrado',
  'foco', 'lampara', 'agua', 'falta', 'suministro', 'reporte', 'problema',
};

/// Palabras significativas (normalizadas) del título y la calle.
/// En reportes antiguos (sin calle) se usa la dirección completa.
/// También se descartan las de la colonia: dos reportes de la misma colonia
/// no son duplicados solo por eso.
Set<String> _palabrasClave(Reporte r) {
  List<String> palabras(String texto) => Texto.normalizar(texto).split(RegExp(r'[^a-z0-9]+'));
  final colonia = palabras(r.colonia).toSet();
  return palabras(
    '${r.titulo} ${r.calle.isEmpty ? r.direccion : '${r.calle} ${r.numero}'}',
  ).where((p) => p.length > 1 && !_palabrasVacias.contains(p) && !colonia.contains(p)).toSet();
}
