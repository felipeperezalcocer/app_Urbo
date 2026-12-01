import 'package:cloud_firestore/cloud_firestore.dart';

import '../modelos/notificacion.dart';
import '../modelos/reporte.dart';
import '../modelos/usuario.dart';
import '../utilidades/texto.dart';
import 'escritura.dart';
import 'geocodificacion.dart';

/// Resultado de crear un reporte.
///
/// [confirmado] es `false` cuando no había internet: el reporte quedó
/// guardado en el teléfono y se enviará al recuperar la conexión.
typedef ReporteCreado = ({Reporte reporte, bool confirmado});

/// Lectura y escritura de reportes en Firestore.
///
/// Las consultas están pensadas para NO requerir índices compuestos, así la
/// app funciona sin configuración extra en la consola de Firebase.
class ReportesServicio {
  ReportesServicio._();

  static final instancia = ReportesServicio._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reportes => _db.collection(Reporte.coleccion);

  /// Convierte el resultado de una consulta en una lista de reportes.
  static List<Reporte> _aLista(QuerySnapshot<Map<String, dynamic>> s) => s.docs.map(Reporte.desdeFirestore).toList();

  /// Reportes más recientes de toda la colonia, en tiempo real.
  Stream<List<Reporte>> recientes({int limite = 30}) =>
      _reportes.orderBy('fechaCreacion', descending: true).limit(limite).snapshots().map(_aLista);

  /// Reportes creados por un usuario, del más reciente al más antiguo.
  /// Se ordenan en el teléfono para evitar un índice compuesto.
  Stream<List<Reporte>> deUsuario(String uid) => _reportes
      .where('autorId', isEqualTo: uid)
      .snapshots()
      .map((s) => _aLista(s)..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion)));

  /// Un reporte en tiempo real; emite `null` si fue eliminado.
  Stream<Reporte?> reporte(String id) =>
      _reportes.doc(id).snapshots().map((d) => d.exists ? Reporte.desdeFirestore(d) : null);

  /// Cuántos reportes hay en cada estado.
  ///
  /// Usa consultas de conteo: Firestore cobra 1 lectura por cada 1000
  /// documentos contados en lugar de descargarlos todos.
  Future<Map<EstadoReporte, int>> conteoPorEstado() async {
    final conteos = await Future.wait([
      for (final estado in EstadoReporte.values) _reportes.where('estado', isEqualTo: estado.clave).count().get(),
    ]);
    return {for (var i = 0; i < EstadoReporte.values.length; i++) EstadoReporte.values[i]: conteos[i].count ?? 0};
  }

  /// Crea un reporte con estado "Pendiente".
  ///
  /// En una sola operación atómica también crea la notificación "Reporte
  /// enviado" del usuario y aumenta su contador de reportes.
  Future<ReporteCreado> crear({
    required Usuario autor,
    required CategoriaReporte categoria,
    String? categoriaPersonalizada,
    required String titulo,
    required DireccionPartes direccion,
    required String descripcion,
    required Coordenadas ubicacion,
  }) async {
    final refReporte = _reportes.doc();
    final refUsuario = _db.collection(Usuario.coleccion).doc(autor.uid);
    final refNotificacion = refUsuario.collection(Notificacion.subcoleccion).doc();

    final tituloLimpio = titulo.trim();
    final personalizada = categoria == CategoriaReporte.otra ? categoriaPersonalizada?.trim() : null;
    // "centro" → "Centro", "colonia centro" → "Col. Centro": así las estadísticas agrupan bien.
    final partes = DireccionPartes(
      calle: Texto.capitalizar(direccion.calle.trim()),
      numero: direccion.numero.trim(),
      colonia: Texto.normalizarColonia(direccion.colonia),
      codigoPostal: direccion.codigoPostal.trim(),
      municipio: Texto.capitalizar(direccion.municipio.trim()),
    );
    final descripcionLimpia = descripcion.trim();

    final lote = _db.batch()
      ..set(refReporte, {
        'titulo': tituloLimpio,
        'categoria': categoria.clave,
        'categoriaPersonalizada': personalizada,
        'direccion': partes.enUnaLinea,
        'calle': partes.calle,
        'numero': partes.numero,
        'colonia': partes.colonia,
        'codigoPostal': partes.codigoPostal,
        'municipio': partes.municipio,
        'descripcion': descripcionLimpia,
        'ubicacion': GeoPoint(ubicacion.latitud, ubicacion.longitud),
        'estado': EstadoReporte.pendiente.clave,
        'autorId': autor.uid,
        'autorNombre': autor.nombreCorto,
        'fechaCreacion': FieldValue.serverTimestamp(),
        'fechaEnProceso': null,
        'fechaResuelto': null,
      })
      ..set(refNotificacion, {
        'tipo': TipoNotificacion.enviado.clave,
        'titulo': 'Reporte enviado',
        'mensaje': 'Recibimos “$tituloLimpio”. Estado: Pendiente.',
        'reporteId': refReporte.id,
        'leida': false,
        'fecha': FieldValue.serverTimestamp(),
      })
      ..update(refUsuario, {'reportesEmitidos': FieldValue.increment(1)});

    final confirmado = await esperarEscritura(lote.commit());

    final reporte = Reporte(
      id: refReporte.id,
      titulo: tituloLimpio,
      categoria: categoria,
      categoriaPersonalizada: personalizada,
      direccion: partes.enUnaLinea,
      calle: partes.calle,
      numero: partes.numero,
      colonia: partes.colonia,
      codigoPostal: partes.codigoPostal,
      municipio: partes.municipio,
      descripcion: descripcionLimpia,
      ubicacion: ubicacion,
      estado: EstadoReporte.pendiente,
      autorId: autor.uid,
      autorNombre: autor.nombreCorto,
      fechaCreacion: DateTime.now(),
    );
    return (reporte: reporte, confirmado: confirmado);
  }

  /// Elimina un reporte (las reglas de Firestore solo lo permiten a su autor
  /// o a un administrador). Devuelve `false` si quedó pendiente por falta de red.
  Future<bool> eliminar(String id) => esperarEscritura(_reportes.doc(id).delete());
}
