import '../modelos/reporte.dart';

/// Conteos básicos de una lista de reportes: por estado, categoría y colonia.
///
/// Lo usan el resumen mensual y la página "Usuarios y estadísticas" del panel.
class ConteoReportes {
  ConteoReportes._(this.total, this.porEstado, this.porCategoria, this.otrasCategorias, this.colonias);

  /// Cuenta los reportes de [reportes] (normalmente sin los archivados).
  factory ConteoReportes.de(Iterable<Reporte> reportes) {
    final porEstado = {for (final e in EstadoReporte.values) e: 0};
    final porCategoria = {for (final c in CategoriaReporte.values) c: 0};
    final otras = <String, int>{};
    final colonias = <String, int>{};
    var total = 0;
    for (final r in reportes) {
      total++;
      porEstado[r.estado] = porEstado[r.estado]! + 1;
      porCategoria[r.categoria] = porCategoria[r.categoria]! + 1;
      if (r.categoria == CategoriaReporte.otra) {
        otras.update(r.nombreCategoria, (n) => n + 1, ifAbsent: () => 1);
      }
      if (r.colonia.isNotEmpty) colonias.update(r.colonia, (n) => n + 1, ifAbsent: () => 1);
    }
    return ConteoReportes._(total, porEstado, porCategoria, _ordenar(otras, 5), _ordenar(colonias, 5));
  }

  final int total;
  final Map<EstadoReporte, int> porEstado;
  final Map<CategoriaReporte, int> porCategoria;

  /// Desglose de "Otra categoría" por nombre escrito (ej. "Drenaje tapado": 3), top 5.
  final List<MapEntry<String, int>> otrasCategorias;

  /// Colonias con más reportes, de mayor a menor (top 5).
  final List<MapEntry<String, int>> colonias;

  int get resueltos => porEstado[EstadoReporte.resuelto]!;

  /// Porcentaje (0–100) que representa [cantidad] del total.
  int porcentaje(int cantidad) => total == 0 ? 0 : (cantidad * 100 / total).round();

  static List<MapEntry<String, int>> _ordenar(Map<String, int> mapa, int maximo) =>
      (mapa.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(maximo).toList();
}

/// Estadísticas de un mes, calculadas a partir de los reportes creados en él.
///
/// El panel ya tiene todos los reportes en memoria (en tiempo real), así que
/// el resumen se calcula ahí mismo sin hacer lecturas extra a Firestore.
class ResumenMensual {
  ResumenMensual._({
    required this.mes,
    required this.reportes,
    required this.conteo,
    required this.porSemana,
    required this.promedioDiasResolucion,
    required this.totalMesAnterior,
  });

  /// Primer día del mes resumido.
  final DateTime mes;

  /// Reportes del mes, del más reciente al más antiguo.
  final List<Reporte> reportes;
  final ConteoReportes conteo;

  /// Reportes por semana del mes: [días 1–7, 8–14, 15–21, 22–28, 29–fin].
  final List<int> porSemana;

  /// Días promedio entre que se creó un reporte y se resolvió (`null` si no hay resueltos).
  final double? promedioDiasResolucion;

  /// Reportes creados el mes anterior (`null` si se desconoce).
  final int? totalMesAnterior;

  int get total => conteo.total;
  int get resueltos => conteo.resueltos;
  Map<EstadoReporte, int> get porEstado => conteo.porEstado;
  Map<CategoriaReporte, int> get porCategoria => conteo.porCategoria;
  List<MapEntry<String, int>> get otrasCategorias => conteo.otrasCategorias;
  List<MapEntry<String, int>> get colonias => conteo.colonias;

  /// Porcentaje (0–100) de reportes del mes que ya están resueltos.
  int get tasaResolucion => conteo.porcentaje(resueltos);

  /// Diferencia contra el mes anterior en porcentaje
  /// (`null` si el mes anterior fue 0 o se desconoce).
  int? get variacionPorcentaje {
    final anterior = totalMesAnterior;
    if (anterior == null || anterior == 0) return null;
    return ((total - anterior) * 100 / anterior).round();
  }

  /// Etiquetas de las semanas según los días reales del mes ("29–31").
  List<String> get etiquetasSemanas {
    final ultimoDia = DateTime(mes.year, mes.month + 1, 0).day;
    return [for (var s = 0; s < porSemana.length; s++) '${s * 7 + 1}–${s == 4 ? ultimoDia : s * 7 + 7}'];
  }

  /// Toma de [todos] los reportes los del mes de [mes] y calcula el resumen,
  /// incluyendo la comparación con el mes anterior.
  static ResumenMensual delMes(DateTime mes, Iterable<Reporte> todos) {
    final inicio = DateTime(mes.year, mes.month);
    final fin = DateTime(mes.year, mes.month + 1);
    final anterior = DateTime(mes.year, mes.month - 1);
    bool enRango(Reporte r, DateTime desde, DateTime hasta) =>
        !r.fechaCreacion.isBefore(desde) && r.fechaCreacion.isBefore(hasta);

    final delMes = todos.where((r) => enRango(r, inicio, fin)).toList()
      ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    final totalAnterior = todos.where((r) => enRango(r, anterior, inicio)).length;
    return calcular(inicio, delMes, totalMesAnterior: totalAnterior);
  }

  /// Calcula las estadísticas a partir de los reportes de un mes.
  static ResumenMensual calcular(DateTime mes, List<Reporte> reportes, {int? totalMesAnterior}) {
    final porSemana = List.filled(5, 0);
    var sumaDias = 0.0;
    var resueltosConFecha = 0;

    for (final r in reportes) {
      porSemana[((r.fechaCreacion.day - 1) ~/ 7).clamp(0, 4)]++;
      final resuelto = r.fechaResuelto;
      if (r.estado == EstadoReporte.resuelto && resuelto != null) {
        sumaDias += resuelto.difference(r.fechaCreacion).inMinutes / (60 * 24);
        resueltosConFecha++;
      }
    }

    return ResumenMensual._(
      mes: DateTime(mes.year, mes.month),
      reportes: reportes,
      conteo: ConteoReportes.de(reportes),
      porSemana: porSemana,
      promedioDiasResolucion: resueltosConFecha == 0 ? null : sumaDias / resueltosConFecha,
      totalMesAnterior: totalMesAnterior,
    );
  }
}
