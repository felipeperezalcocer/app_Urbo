/// Formatos de fecha en español usados en toda la app.
///
/// Se implementan a mano (sin el paquete `intl`) porque solo se necesitan
/// unos pocos formatos y así la app pesa menos.
abstract final class FormatoFecha {
  static const meses = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static String _dos(int n) => n.toString().padLeft(2, '0');

  /// "26/10/2026"
  static String fecha(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

  /// "21/10"
  static String diaMes(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}';

  /// "2:32 p. m."
  static String hora(DateTime d) {
    final h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final sufijo = d.hour < 12 ? 'a. m.' : 'p. m.';
    return '$h12:${_dos(d.minute)} $sufijo';
  }

  /// "26/10/2026 · 2:32 p. m."
  static String fechaHora(DateTime d) => '${fecha(d)} · ${hora(d)}';

  /// "Octubre 2026"
  static String mesAnio(DateTime d) => '${meses[d.month - 1]} ${d.year}';

  /// Tiempo transcurrido para notificaciones: "Hace 1 min", "Hace 2 h",
  /// "Ayer" o "21/10".
  static String relativa(DateTime d, {DateTime? ahora}) {
    final referencia = ahora ?? DateTime.now();
    final diferencia = referencia.difference(d);
    if (diferencia.inMinutes < 1) return 'Ahora';
    if (diferencia.inMinutes < 60) return 'Hace ${diferencia.inMinutes} min';
    if (esMismoDia(d, referencia)) return 'Hace ${diferencia.inHours} h';
    if (esMismoDia(d, referencia.subtract(const Duration(days: 1)))) return 'Ayer';
    return diaMes(d);
  }

  /// Indica si dos fechas caen el mismo día del calendario.
  static bool esMismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
