import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/tema/colores.dart';

/// Radio de las esquinas superiores de la "hoja" clara.
const radioHoja = 28.0;

/// Estructura común de las pantallas de URBO (ver bocetos):
/// fondo negro arriba con el encabezado y una "hoja" gris clara con esquinas
/// redondeadas que contiene el contenido.
class PantallaHoja extends StatelessWidget {
  const PantallaHoja({
    super.key,
    required this.cuerpo,
    this.titulo,
    this.encabezado,
    this.iconoRegresar = Icons.arrow_back_ios_new_rounded,
    this.alRegresar,
    this.mostrarRegresar = true,
    this.pie,
    this.botonFlotante,
    this.menu,
    this.barraInferior,
  });

  /// Título del encabezado (ej. "Mis reportes"). Se ignora si hay [encabezado].
  final String? titulo;

  /// Encabezado personalizado (ej. el buscador de Inicio).
  final Widget? encabezado;

  /// Icono para regresar (flecha o "X").
  final IconData iconoRegresar;

  /// Acción al regresar; por defecto cierra la pantalla.
  final VoidCallback? alRegresar;
  final bool mostrarRegresar;

  /// Contenido dentro de la hoja.
  final Widget cuerpo;

  /// Área fija al fondo (ej. botón "Enviar reporte").
  final Widget? pie;
  final Widget? botonFlotante;

  /// Menú lateral (solo en Inicio).
  final Widget? menu;

  /// Barra de menú inferior (solo en Inicio). Si existe, el [botonFlotante]
  /// se acomoda en el hueco central de la barra.
  final Widget? barraInferior;

  @override
  Widget build(BuildContext context) {
    final conBarra = barraInferior != null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Con barra negra abajo, la barra de navegación del sistema también va negra.
      value: conBarra
          ? estiloBarrasSistema.copyWith(
              systemNavigationBarColor: UrboColores.negro,
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : estiloBarrasSistema,
      child: Scaffold(
        backgroundColor: UrboColores.fondo,
        drawer: menu,
        drawerScrimColor: Colors.black.withValues(alpha: 0.55),
        floatingActionButton: botonFlotante,
        floatingActionButtonLocation: conBarra ? FloatingActionButtonLocation.centerDocked : null,
        bottomNavigationBar: barraInferior,
        body: Column(
          children: [
            ColoredBox(
              color: UrboColores.negro,
              child: Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child:
                        encabezado ??
                        _EncabezadoTitulo(
                          titulo: titulo ?? '',
                          icono: iconoRegresar,
                          mostrarRegresar: mostrarRegresar,
                          alRegresar: alRegresar ?? () => Navigator.of(context).maybePop(),
                        ),
                  ),
                  const BordeHoja(),
                ],
              ),
            ),
            Expanded(child: cuerpo),
            if (pie != null)
              SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 16),
                child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: pie),
              ),
          ],
        ),
      ),
    );
  }
}

/// Estilo de las barras del sistema: iconos blancos arriba (sobre negro)
/// y barra de navegación clara abajo.
const estiloBarrasSistema = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: UrboColores.fondo,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Franja con las esquinas redondeadas donde empieza la hoja clara.
class BordeHoja extends StatelessWidget {
  const BordeHoja({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: radioHoja,
      decoration: const BoxDecoration(
        color: UrboColores.fondo,
        borderRadius: BorderRadius.vertical(top: Radius.circular(radioHoja)),
      ),
    );
  }
}

/// Encabezado estándar: botón para regresar + título en blanco.
class _EncabezadoTitulo extends StatelessWidget {
  const _EncabezadoTitulo({
    required this.titulo,
    required this.icono,
    required this.mostrarRegresar,
    required this.alRegresar,
  });

  final String titulo;
  final IconData icono;
  final bool mostrarRegresar;
  final VoidCallback alRegresar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          const SizedBox(width: 4),
          if (mostrarRegresar)
            IconButton(
              onPressed: alRegresar,
              icon: Icon(icono, color: Colors.white, size: 24),
              tooltip: 'Regresar',
            )
          else
            const SizedBox(width: 16),
          Expanded(
            child: Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }
}
