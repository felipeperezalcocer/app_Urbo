import 'package:cloud_firestore/cloud_firestore.dart';

/// Categorías fijas de un reporte. "otra" permite escribir una categoría libre.
///
/// [clave] es el valor que se guarda en Firestore; no lo cambies una vez que
/// haya datos reales, o los reportes existentes dejarán de reconocerse.
enum CategoriaReporte {
  baches('baches', 'Baches', 'Hoyos en calles o banquetas', 'Baches'),
  postes('postes_sin_luz', 'Postes sin luz', 'Luminarias fundidas o apagadas', 'Luz'),
  agua('falta_de_agua', 'Falta de agua', 'Sin suministro de agua potable', 'Agua'),
  otra('otra', 'Otra categoría', 'Ej. basura, drenaje, árbol caído', 'Otras');

  const CategoriaReporte(this.clave, this.nombre, this.descripcion, this.nombreCorto);

  final String clave;
  final String nombre;
  final String descripcion;

  /// Nombre usado en los filtros (chips) de las listas.
  final String nombreCorto;

  /// Convierte el valor guardado en Firestore a la categoría correspondiente.
  static CategoriaReporte desdeClave(String? clave) =>
      values.firstWhere((c) => c.clave == clave, orElse: () => CategoriaReporte.otra);
}

/// Estados por los que pasa un reporte, en orden.
enum EstadoReporte {
  pendiente('pendiente', 'Pendiente'),
  enProceso('en_proceso', 'En proceso'),
  resuelto('resuelto', 'Resuelto');

  const EstadoReporte(this.clave, this.nombre);

  final String clave;
  final String nombre;

  /// Convierte el valor guardado en Firestore al estado correspondiente.
  static EstadoReporte desdeClave(String? clave) =>
      values.firstWhere((e) => e.clave == clave, orElse: () => EstadoReporte.pendiente);
}

/// Punto exacto en el mapa (latitud y longitud en grados).
typedef Coordenadas = ({double latitud, double longitud});

/// Un reporte ciudadano (documento de la colección `reportes`).
///
/// Los reportes creados antes de que existiera el mapa solo tienen
/// [direccion] (texto libre); los nuevos guardan la dirección por partes,
/// la [descripcion] del problema y la [ubicacion] exacta.
class Reporte {
  const Reporte({
    required this.id,
    required this.titulo,
    required this.categoria,
    required this.direccion,
    required this.colonia,
    required this.estado,
    required this.autorId,
    required this.autorNombre,
    required this.fechaCreacion,
    this.categoriaPersonalizada,
    this.calle = '',
    this.numero = '',
    this.codigoPostal = '',
    this.municipio = '',
    this.descripcion = '',
    this.ubicacion,
    this.fechaEnProceso,
    this.fechaResuelto,
    this.archivado = false,
    this.noDuplicado = false,
  });

  /// Nombre de la colección en Firestore.
  static const coleccion = 'reportes';

  // Límites de texto (se validan en la app y en las reglas de Firestore).
  static const maxTitulo = 60;
  static const maxCategoriaPersonalizada = 30;
  static const maxCalle = 80;
  static const maxNumero = 10;
  static const maxColonia = 60;
  static const maxMunicipio = 60;
  static const maxDescripcion = 500;

  final String id;
  final String titulo;
  final CategoriaReporte categoria;

  /// Texto libre cuando [categoria] es [CategoriaReporte.otra] (ej. "Drenaje tapado").
  final String? categoriaPersonalizada;

  /// Dirección completa en una línea ("Calle Hidalgo #12, Col. Centro, C.P. 86690, Cunduacán").
  final String direccion;
  final String calle;

  /// Número exterior; vacío significa "sin número".
  final String numero;
  final String colonia;
  final String codigoPostal;
  final String municipio;

  /// Descripción del problema y del lugar escrita por el vecino.
  final String descripcion;

  /// Punto marcado en el mapa (`null` en reportes antiguos).
  final Coordenadas? ubicacion;
  final EstadoReporte estado;
  final String autorId;
  final String autorNombre;
  final DateTime fechaCreacion;
  final DateTime? fechaEnProceso;
  final DateTime? fechaResuelto;

  /// El comité lo archivó (ya resuelto) para depurar la lista del panel.
  final bool archivado;

  /// El comité revisó la alerta de duplicado y confirmó que no lo es.
  final bool noDuplicado;

  /// Nombre que se muestra de la categoría (usa la personalizada si existe).
  String get nombreCategoria {
    final personalizada = categoriaPersonalizada?.trim() ?? '';
    if (categoria == CategoriaReporte.otra && personalizada.isNotEmpty) {
      return personalizada;
    }
    return categoria.nombre;
  }

  /// Texto corto de ubicación para las tarjetas: la colonia o, si no hay,
  /// la dirección completa.
  String get ubicacionCorta => colonia.isNotEmpty ? colonia : direccion;

  /// Une las partes de una dirección en una línea legible.
  static String unirDireccion({
    required String calle,
    required String numero,
    required String colonia,
    required String codigoPostal,
    required String municipio,
  }) {
    final partes = [
      '${calle.trim()} ${numero.trim().isEmpty ? 's/n' : '#${numero.trim()}'}',
      colonia.trim(),
      if (codigoPostal.trim().isNotEmpty) 'C.P. ${codigoPostal.trim()}',
      municipio.trim(),
    ];
    return partes.where((p) => p.isNotEmpty).join(', ');
  }

  /// Crea un [Reporte] a partir de un documento de Firestore.
  factory Reporte.desdeFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final punto = d['ubicacion'];
    return Reporte(
      id: doc.id,
      titulo: d['titulo'] as String? ?? '',
      categoria: CategoriaReporte.desdeClave(d['categoria'] as String?),
      categoriaPersonalizada: d['categoriaPersonalizada'] as String?,
      direccion: d['direccion'] as String? ?? '',
      calle: d['calle'] as String? ?? '',
      numero: d['numero'] as String? ?? '',
      colonia: d['colonia'] as String? ?? '',
      codigoPostal: d['codigoPostal'] as String? ?? '',
      municipio: d['municipio'] as String? ?? '',
      descripcion: d['descripcion'] as String? ?? '',
      ubicacion: punto is GeoPoint ? (latitud: punto.latitude, longitud: punto.longitude) : null,
      estado: EstadoReporte.desdeClave(d['estado'] as String?),
      autorId: d['autorId'] as String? ?? '',
      autorNombre: d['autorNombre'] as String? ?? '',
      // Justo después de crear un reporte sin conexión la marca del servidor
      // aún no existe; mientras tanto se usa la hora local.
      fechaCreacion: _fecha(d['fechaCreacion']) ?? DateTime.now(),
      fechaEnProceso: _fecha(d['fechaEnProceso']),
      fechaResuelto: _fecha(d['fechaResuelto']),
      archivado: d['archivado'] as bool? ?? false,
      noDuplicado: d['noDuplicado'] as bool? ?? false,
    );
  }

  /// Convierte un valor de Firestore a [DateTime] (o `null`).
  static DateTime? _fecha(Object? valor) => valor is Timestamp ? valor.toDate() : null;
}
