import 'package:flutter/material.dart';

import '../modelos/reporte.dart';

/// Iconos de URBO que se pueden cambiar sin tocar el código.
///
/// ► PARA CAMBIAR UN ICONO: reemplaza el archivo en `assets/iconos/`
///   conservando el mismo nombre (ej. `baches.png`) y vuelve a compilar.
///   Formato recomendado (ver README.md -> "Cambiar los iconos"):
///   - PNG de 192×192 px con fondo transparente.
///   - Un solo color (cualquiera): la app lo pinta de blanco o negro
///     según dónde se muestre, así que solo importa la silueta.
///   - Deja unos 16 px de margen por lado (dibujo dentro de 160×160 px).
///
/// Si un archivo falta o está dañado, la app muestra el icono original
/// dibujado en el código, así que nunca se queda un hueco.
abstract final class UrboIconos {
  static const _carpeta = 'assets/iconos';

  // Categorías (filtros de Inicio, tarjetas de reportes y panel web).
  static const todos = '$_carpeta/todos.png';
  static const baches = '$_carpeta/baches.png';
  static const luz = '$_carpeta/luz.png';
  static const agua = '$_carpeta/agua.png';
  static const otras = '$_carpeta/otras.png';

  // Barra de menú inferior de Inicio.
  static const inicio = '$_carpeta/inicio.png';
  static const misReportes = '$_carpeta/mis_reportes.png';
  static const avisos = '$_carpeta/avisos.png';
  static const perfil = '$_carpeta/perfil.png';

  /// Archivo del icono de una categoría.
  static String deCategoria(CategoriaReporte categoria) => switch (categoria) {
    CategoriaReporte.baches => baches,
    CategoriaReporte.postes => luz,
    CategoriaReporte.agua => agua,
    CategoriaReporte.otra => otras,
  };
}

/// Dibuja un icono de `assets/iconos/` pintado del [color] indicado.
/// Si el archivo no se puede cargar, muestra [respaldo].
class IconoArchivo extends StatelessWidget {
  const IconoArchivo({
    super.key,
    required this.ruta,
    required this.respaldo,
    this.tamano = 24,
    this.color = Colors.white,
  });

  final String ruta;
  final double tamano;
  final Color color;

  /// Icono que se muestra si falta el archivo (normalmente el original).
  final Widget respaldo;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      ruta,
      width: tamano,
      height: tamano,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      // Carga la imagen al tamaño en que se dibuja (ahorra memoria).
      cacheWidth: (tamano * MediaQuery.devicePixelRatioOf(context)).round(),
      // Evita un parpadeo al redibujar la misma imagen.
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => respaldo,
    );
  }
}
