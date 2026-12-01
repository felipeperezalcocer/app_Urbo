import 'package:cloud_firestore/cloud_firestore.dart';

/// Roles posibles. Los vecinos se registran en la app; los administradores
/// se crean manualmente en Firebase (ver README.md).
enum RolUsuario {
  vecino('vecino', 'Vecino'),
  administrador('administrador', 'Administrador');

  const RolUsuario(this.clave, this.nombre);

  final String clave;
  final String nombre;

  static RolUsuario desdeClave(String? clave) =>
      values.firstWhere((r) => r.clave == clave, orElse: () => RolUsuario.vecino);
}

/// Perfil de un usuario (documento `usuarios/{uid}`).
class Usuario {
  const Usuario({
    required this.uid,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.rol,
    this.notificacionesActivas = true,
    this.reportesEmitidos = 0,
    this.colonia = '',
    this.fechaRegistro,
  });

  /// Nombre de la colección en Firestore.
  static const coleccion = 'usuarios';

  final String uid;
  final String nombre;
  final String apellidos;
  final String correo;
  final RolUsuario rol;

  /// Si el usuario quiere recibir notificaciones push.
  final bool notificacionesActivas;

  /// Contador histórico de reportes enviados (lo usa el panel web).
  final int reportesEmitidos;

  /// Colonia del comité (solo administradores, ej. "Col. Centro"). Opcional.
  final String colonia;

  /// Cuándo se creó la cuenta (las cuentas creadas a mano pueden no tenerla).
  final DateTime? fechaRegistro;

  /// "Felipe Pérez Alcocer"
  String get nombreCompleto => '$nombre $apellidos'.trim();

  /// "Felipe" (para el saludo de inicio).
  String get primerNombre => _primeraPalabra(nombre);

  /// "Felipe Pérez" (primer nombre + primer apellido).
  String get nombreCorto => '${_primeraPalabra(nombre)} ${_primeraPalabra(apellidos)}'.trim();

  /// "FP" (iniciales para el avatar).
  String get iniciales {
    final n = nombre.trim();
    final a = apellidos.trim();
    final inicial1 = n.isNotEmpty ? n[0] : '';
    final inicial2 = a.isNotEmpty ? a[0] : '';
    final resultado = '$inicial1$inicial2'.toUpperCase();
    return resultado.isEmpty ? '?' : resultado;
  }

  /// Crea un [Usuario] a partir de un documento de Firestore.
  factory Usuario.desdeFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Usuario(
      uid: doc.id,
      nombre: d['nombre'] as String? ?? '',
      apellidos: d['apellidos'] as String? ?? '',
      correo: d['correo'] as String? ?? '',
      rol: RolUsuario.desdeClave(d['rol'] as String?),
      notificacionesActivas: d['notificacionesActivas'] as bool? ?? true,
      reportesEmitidos: (d['reportesEmitidos'] as num?)?.toInt() ?? 0,
      colonia: d['colonia'] as String? ?? '',
      fechaRegistro: d['fechaRegistro'] is Timestamp ? (d['fechaRegistro'] as Timestamp).toDate() : null,
    );
  }

  static String _primeraPalabra(String texto) {
    final partes = texto.trim().split(RegExp(r'\s+'));
    return partes.isEmpty ? '' : partes.first;
  }
}
