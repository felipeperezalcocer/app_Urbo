/// Utilidades para trabajar con texto en español.
abstract final class Texto {
  static const _conAcento = 'áàäâéèëêíìïîóòöôúùüûñÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
  static const _sinAcento = 'aaaaeeeeiiiioooouuuunAAAAEEEEIIIIOOOOUUUUN';

  /// Quita acentos y pasa a minúsculas para hacer búsquedas tolerantes:
  /// "Juárez" y "juarez" se consideran iguales.
  static String normalizar(String texto) {
    final buffer = StringBuffer();
    for (final rune in texto.runes) {
      final caracter = String.fromCharCode(rune);
      final i = _conAcento.indexOf(caracter);
      buffer.write(i >= 0 ? _sinAcento[i] : caracter);
    }
    return buffer.toString().toLowerCase();
  }

  // Prefijos comunes de asentamientos en Tabasco y en México.
  static final _regexColonia = RegExp(
    r'\b(col\.|colonia|pob\.|poblado|fracc\.|fraccionamiento|ra\.|rancher[ií]a|'
    r'barrio|bo\.|villa|ejido|unidad hab(?:\.|itacional))\s*([^,.;\n]+)',
    caseSensitive: false,
  );

  /// Intenta detectar la colonia dentro de una dirección escrita a mano.
  ///
  /// "Calle Hidalgo s/n, Col. Centro. Frente a la escuela" → "Col. Centro".
  /// Devuelve una cadena vacía si no encuentra ninguna.
  static String extraerColonia(String direccion) {
    final coincidencia = _regexColonia.firstMatch(direccion);
    if (coincidencia == null) return '';
    var prefijo = coincidencia.group(1)!.trim();
    final nombre = coincidencia.group(2)!.trim();
    if (nombre.isEmpty) return '';
    // Se unifica "colonia"/"COL." a "Col." para que las estadísticas agrupen bien.
    final p = normalizar(prefijo);
    prefijo = prefijo[0].toUpperCase() + prefijo.substring(1).toLowerCase();
    if (p.startsWith('col')) prefijo = 'Col.';
    if (p.startsWith('pob')) prefijo = 'Pob.';
    if (p.startsWith('fracc')) prefijo = 'Fracc.';
    if (p.startsWith('ra')) prefijo = 'Ra.';
    final nombreLimpio = nombre.length > 40 ? nombre.substring(0, 40).trim() : nombre;
    return '$prefijo ${capitalizar(nombreLimpio)}';
  }

  /// Colonia escrita por el vecino, unificada para las estadísticas:
  /// "colonia centro" → "Col. Centro"; "pob. gregorio méndez" → "Pob. Gregorio Méndez".
  /// Si no trae prefijo (Col., Pob., Fracc., Ra., Barrio…) se asume colonia:
  /// "las flores" → "Col. Las Flores".
  static String normalizarColonia(String texto) {
    final limpio = texto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpio.isEmpty) return '';
    final conPrefijo = extraerColonia(limpio);
    return conPrefijo.isNotEmpty ? conPrefijo : 'Col. ${capitalizar(limpio)}';
  }

  /// "gregorio méndez" → "Gregorio Méndez" (deja en minúscula palabras como "de").
  static String capitalizar(String texto) {
    const menores = {'de', 'del', 'la', 'las', 'los', 'y'};
    final palabras = texto.split(RegExp(r'\s+'));
    return [
      for (var i = 0; i < palabras.length; i++)
        if (palabras[i].isEmpty)
          ''
        else if (i > 0 && menores.contains(palabras[i].toLowerCase()))
          palabras[i].toLowerCase()
        else
          palabras[i][0].toUpperCase() + palabras[i].substring(1),
    ].join(' ');
  }
}
