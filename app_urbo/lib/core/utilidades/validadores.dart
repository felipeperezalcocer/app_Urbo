/// Validaciones de formularios. Cada función devuelve el mensaje de error
/// o `null` si el valor es válido (formato que espera `TextFormField.validator`).
abstract final class Validadores {
  static final _regexCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Longitud mínima de contraseña que pide el registro.
  static const minContrasena = 8;

  static String? requerido(String? valor, {String campo = 'Este campo'}) =>
      (valor == null || valor.trim().isEmpty) ? '$campo ${_concordar(campo, 'obligatorio')}' : null;

  /// Ajusta el verbo y el adjetivo al artículo del campo, para no mostrar
  /// mensajes como «La contraseña es obligatorio» (error 19 de las pruebas):
  /// «La …» → «es obligatoria», «Los …» → «son obligatorios», «Las …» → «son obligatorias».
  static String _concordar(String campo, String adjetivo) {
    final articulo = campo.split(' ').first.toLowerCase();
    return switch (articulo) {
      'la' => 'es ${adjetivo.substring(0, adjetivo.length - 1)}a',
      'los' => 'son ${adjetivo}s',
      'las' => 'son ${adjetivo.substring(0, adjetivo.length - 1)}as',
      _ => 'es $adjetivo',
    };
  }

  static String? correo(String? valor) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return 'Escribe tu correo electrónico';
    if (!_regexCorreo.hasMatch(v)) return 'El correo no es válido';
    return null;
  }

  static String? contrasena(String? valor) {
    final v = valor ?? '';
    if (v.isEmpty) return 'Escribe una contraseña';
    if (v.length < minContrasena) return 'Mínimo $minContrasena caracteres';
    return null;
  }

  /// Comprueba que la confirmación coincida con la contraseña original.
  static String? confirmarContrasena(String? valor, String original) {
    if ((valor ?? '').isEmpty) return 'Repite tu contraseña';
    if (valor != original) return 'Las contraseñas no coinciden';
    return null;
  }

  static String? nombre(String? valor, {String campo = 'El nombre'}) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return '$campo ${_concordar(campo, 'obligatorio')}';
    if (v.length < 2) return '$campo ${_concordar(campo, 'muy corto')}';
    return null;
  }
}
