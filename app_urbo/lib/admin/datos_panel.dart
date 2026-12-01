import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/modelos/reporte.dart';
import '../core/modelos/usuario.dart';
import '../core/servicios/duplicados.dart';
import '../core/utilidades/errores.dart';

/// Datos del panel en tiempo real: todos los reportes y usuarios.
///
/// El panel escucha las colecciones completas (una colonia tiene cientos o
/// pocos miles de documentos) para que filtros, búsquedas, estadísticas y el
/// resumen mensual se calculen al instante sin volver a consultar Firestore.
/// Cada documento se lee una vez y después solo se reciben los cambios.
class DatosPanel extends ChangeNotifier {
  DatosPanel._();

  static final instancia = DatosPanel._();

  /// Todos los reportes, del más reciente al más antiguo (`null` mientras cargan).
  List<Reporte>? reportes;

  /// Todos los usuarios (vecinos y administradores).
  List<Usuario>? usuarios;

  /// Reportes que parecen duplicados: id del reporte → datos del duplicado.
  Map<String, PosibleDuplicado> duplicados = const {};

  /// Mensaje de error si alguna colección no se pudo leer.
  String? error;

  /// Reportes ya convertidos, por id: al llegar un cambio solo se convierten
  /// los documentos que cambiaron, no la colección completa.
  final _reportesPorId = <String, Reporte>{};

  /// Último estado de la colección que falta procesar y temporizador que agrupa
  /// las ráfagas de cambios (error 21 de las pruebas de carga: con muchos
  /// reportes seguidos, recalcular todo en cada uno congelaba el panel).
  QuerySnapshot<Map<String, dynamic>>? _pendiente;
  Timer? _agrupador;
  DateTime _ultimoCalculo = DateTime(2000);

  /// Tiempo mínimo entre dos recálculos de la tabla y los duplicados.
  static const _intervalo = Duration(milliseconds: 800);

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subReportes;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subUsuarios;
  Map<String, Usuario> _usuariosPorId = const {};

  /// Reportes que no están archivados (los que se trabajan día a día).
  Iterable<Reporte> get activos => (reportes ?? const <Reporte>[]).where((r) => !r.archivado);

  /// Busca un reporte por id (`null` si no existe o fue eliminado).
  Reporte? reporte(String id) {
    for (final r in reportes ?? const <Reporte>[]) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Busca un usuario por id (para mostrar el correo de quien reportó).
  Usuario? usuario(String uid) => _usuariosPorId[uid];

  /// Empieza a escuchar Firestore. Se llama al entrar un administrador.
  void iniciar() {
    final db = FirebaseFirestore.instance;
    _subReportes ??= db
        .collection(Reporte.coleccion)
        .orderBy('fechaCreacion', descending: true)
        .snapshots()
        .listen(_alRecibirReportes, onError: _alFallar);
    _subUsuarios ??= db.collection(Usuario.coleccion).snapshots().listen((s) {
      usuarios = s.docs.map(Usuario.desdeFirestore).toList()
        ..sort((a, b) => a.nombreCompleto.toLowerCase().compareTo(b.nombreCompleto.toLowerCase()));
      _usuariosPorId = {for (final u in usuarios!) u.uid: u};
      notifyListeners();
    }, onError: _alFallar);
  }

  /// Guarda los cambios recibidos y programa el recálculo. Si llegan varios
  /// cambios seguidos, se procesan juntos como máximo una vez cada [_intervalo];
  /// el primero (al abrir el panel) se procesa de inmediato.
  void _alRecibirReportes(QuerySnapshot<Map<String, dynamic>> s) {
    for (final cambio in s.docChanges) {
      if (cambio.type == DocumentChangeType.removed) {
        _reportesPorId.remove(cambio.doc.id);
      } else {
        _reportesPorId[cambio.doc.id] = Reporte.desdeFirestore(cambio.doc);
      }
    }
    _pendiente = s;
    if (_agrupador != null) return;
    final espera = _intervalo - DateTime.now().difference(_ultimoCalculo);
    _agrupador = Timer(espera.isNegative ? Duration.zero : espera, _procesarReportes);
  }

  /// Arma la lista en el orden de Firestore y recalcula los duplicados.
  void _procesarReportes() {
    _agrupador = null;
    final s = _pendiente;
    if (s == null) return;
    _ultimoCalculo = DateTime.now();
    reportes = [for (final d in s.docs) _reportesPorId[d.id] ??= Reporte.desdeFirestore(d)];
    duplicados = detectarDuplicados(reportes!);
    error = null;
    notifyListeners();
  }

  /// Deja de escuchar y borra los datos (al cerrar sesión).
  void detener() {
    _agrupador?.cancel();
    _agrupador = null;
    _pendiente = null;
    _reportesPorId.clear();
    _subReportes?.cancel();
    _subUsuarios?.cancel();
    _subReportes = null;
    _subUsuarios = null;
    reportes = null;
    usuarios = null;
    duplicados = const {};
    _usuariosPorId = const {};
    error = null;
    notifyListeners();
  }

  void _alFallar(Object e) {
    error = mensajeDeError(e);
    notifyListeners();
  }
}
