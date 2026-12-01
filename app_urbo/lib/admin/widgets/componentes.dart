import 'package:flutter/material.dart';

import '../../core/modelos/reporte.dart';
import '../../core/servicios/resumen_mensual.dart';
import '../../core/tema/colores.dart';
import '../../core/widgets/categoria_estado.dart';

/// Título de una página del panel, con subtítulo y una acción a la derecha
/// (buscador o botón). En pantallas angostas la acción baja a otra línea.
class EncabezadoPagina extends StatelessWidget {
  const EncabezadoPagina({super.key, required this.titulo, required this.subtitulo, this.enVivo = false, this.accion});

  final String titulo;
  final String subtitulo;

  /// Muestra la etiqueta verde "En tiempo real".
  final bool enVivo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            if (enVivo) const _EtiquetaEnVivo(),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitulo, style: const TextStyle(fontSize: 14.5, color: UrboColores.textoSecundario)),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (accion == null) return textos;
        if (c.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [textos, const SizedBox(height: 16), accion!],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: textos),
            const SizedBox(width: 24),
            accion!,
          ],
        );
      },
    );
  }
}

class _EtiquetaEnVivo extends StatelessWidget {
  const _EtiquetaEnVivo();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: UrboColores.resueltoSuave, borderRadius: BorderRadius.circular(13)),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 4.5, backgroundColor: UrboColores.resuelto),
          SizedBox(width: 6),
          Text(
            'En tiempo real',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: UrboColores.resueltoTexto),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta blanca con borde, base de todos los bloques del panel.
class TarjetaPanel extends StatelessWidget {
  const TarjetaPanel({super.key, required this.child, this.relleno = const EdgeInsets.all(24)});

  final Widget child;
  final EdgeInsets relleno;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: relleno,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UrboColores.borde),
      ),
      child: child,
    );
  }
}

/// Indicador numérico ("Total de reportes 245 · +18 esta semana").
class TarjetaIndicador extends StatelessWidget {
  const TarjetaIndicador({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.detalle,
    required this.icono,
    this.fondoIcono = UrboColores.grisAviso,
    this.colorIcono = UrboColores.negro,
  });

  final String etiqueta;
  final String valor;
  final String detalle;
  final IconData icono;
  final Color fondoIcono;
  final Color colorIcono;

  @override
  Widget build(BuildContext context) {
    return TarjetaPanel(
      relleno: const EdgeInsets.fromLTRB(22, 20, 20, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: UrboColores.textoSecundario,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(valor, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.05)),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(detalle, style: const TextStyle(fontSize: 12.5, color: UrboColores.textoTenue)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: fondoIcono, shape: BoxShape.circle),
            child: Icon(icono, size: 20, color: colorIcono),
          ),
        ],
      ),
    );
  }
}

/// Coloca tarjetas en una fila (4 en pantalla ancha, 2 en mediana, 1 en angosta).
class FilaTarjetas extends StatelessWidget {
  const FilaTarjetas({super.key, required this.children, this.espacio = 24});

  final List<Widget> children;
  final double espacio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final porFila = c.maxWidth >= 1000 ? children.length : (c.maxWidth >= 560 ? 2 : 1);
        if (porFila == children.length) {
          // Todas caben en una fila: misma altura aunque algún texto ocupe dos líneas.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) SizedBox(width: espacio),
                  Expanded(child: children[i]),
                ],
              ],
            ),
          );
        }
        final ancho = (c.maxWidth - espacio * (porFila - 1)) / porFila;
        return Wrap(
          spacing: espacio,
          runSpacing: espacio,
          children: [for (final hijo in children) SizedBox(width: ancho, child: hijo)],
        );
      },
    );
  }
}

/// Chip de filtro ("Todas", "Baches"…), negro cuando está activo.
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({super.key, required this.texto, required this.activo, required this.alTocar});

  final String texto;
  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: activo ? UrboColores.negro : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: activo ? UrboColores.negro : UrboColores.borde)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: activo ? Colors.white : UrboColores.negro,
            ),
          ),
        ),
      ),
    );
  }
}

/// Selector tipo "Estado: Todos ⌄" que abre un menú con las opciones.
class SelectorOpcion<T> extends StatelessWidget {
  const SelectorOpcion({
    super.key,
    required this.valor,
    required this.opciones,
    required this.alCambiar,
    this.prefijo = '',
  });

  final T valor;

  /// Opciones disponibles: valor → texto visible.
  final Map<T, String> opciones;
  final ValueChanged<T> alCambiar;

  /// Texto antes del valor (ej. "Estado: ").
  final String prefijo;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: '',
      initialValue: valor,
      onSelected: alCambiar,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (_) => [
        for (final e in opciones.entries)
          PopupMenuItem(
            value: e.key,
            child: Text(e.value, style: const TextStyle(fontSize: 13.5)),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 14, right: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: UrboColores.borde),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$prefijo${opciones[valor]}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: UrboColores.textoSecundario),
          ],
        ),
      ),
    );
  }
}

/// Caja de búsqueda con lupa.
class CampoBusqueda extends StatelessWidget {
  const CampoBusqueda({super.key, required this.pista, required this.alCambiar, this.ancho = 340, this.alto = 44});

  final String pista;
  final ValueChanged<String> alCambiar;
  final double ancho;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: UrboColores.borde),
    );
    return SizedBox(
      width: ancho,
      height: alto,
      child: TextField(
        onChanged: alCambiar,
        style: const TextStyle(fontSize: 13.5),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          hintText: pista,
          hintStyle: const TextStyle(fontSize: 13.5, color: UrboColores.textoTenue),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          contentPadding: EdgeInsets.zero,
          border: borde,
          enabledBorder: borde,
          focusedBorder: borde.copyWith(borderSide: const BorderSide(color: UrboColores.negro, width: 1.4)),
        ),
      ),
    );
  }
}

/// Casilla de selección con el estilo de la tabla (negra con palomita).
/// [valor] `null` dibuja el estado intermedio (algunos seleccionados).
class Casilla extends StatelessWidget {
  const Casilla({super.key, required this.valor, required this.alCambiar, this.sobreNegro = false});

  final bool? valor;
  final VoidCallback alCambiar;

  /// Versión para la barra negra de acciones masivas (casilla blanca).
  final bool sobreNegro;

  @override
  Widget build(BuildContext context) {
    final marcada = valor != false;
    final relleno = sobreNegro ? Colors.white : UrboColores.negro;
    final marca = sobreNegro ? UrboColores.negro : Colors.white;
    return InkWell(
      onTap: alCambiar,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: marcada ? relleno : Colors.white,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: marcada ? relleno : const Color(0xFFC4C4C4), width: 1.5),
          ),
          child: switch (valor) {
            true => Icon(Icons.check_rounded, size: 15, color: marca),
            null => Center(child: Container(width: 12, height: 2.4, color: marca)),
            false => null,
          },
        ),
      ),
    );
  }
}

/// Botones de página: ‹ 1 2 3 … 31 ›
class Paginacion extends StatelessWidget {
  const Paginacion({super.key, required this.pagina, required this.totalPaginas, required this.alCambiar});

  /// Página actual, empezando en 0.
  final int pagina;
  final int totalPaginas;
  final ValueChanged<int> alCambiar;

  /// Páginas a mostrar; `null` representa los puntos suspensivos.
  List<int?> get _visibles {
    if (totalPaginas <= 7) return [for (var i = 0; i < totalPaginas; i++) i];
    final cerca = {
      0,
      totalPaginas - 1,
      pagina - 1,
      pagina,
      pagina + 1,
    }.where((p) => p >= 0 && p < totalPaginas).toList()..sort();
    final resultado = <int?>[];
    for (final p in cerca) {
      if (resultado.isNotEmpty && p - resultado.last! > 1) resultado.add(null);
      resultado.add(p);
    }
    return resultado;
  }

  @override
  Widget build(BuildContext context) {
    if (totalPaginas <= 1) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      children: [
        _Boton(texto: '‹', alTocar: pagina > 0 ? () => alCambiar(pagina - 1) : null),
        for (final p in _visibles)
          p == null
              ? const _Boton(texto: '…', alTocar: null)
              : _Boton(texto: '${p + 1}', activo: p == pagina, alTocar: () => alCambiar(p)),
        _Boton(texto: '›', alTocar: pagina < totalPaginas - 1 ? () => alCambiar(pagina + 1) : null),
      ],
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.texto, required this.alTocar, this.activo = false});

  final String texto;
  final VoidCallback? alTocar;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: activo ? UrboColores.negro : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: activo ? UrboColores.negro : UrboColores.borde),
      ),
      child: InkWell(
        onTap: activo ? null : alTocar,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: activo
                    ? Colors.white
                    : (alTocar == null && texto != '…' ? UrboColores.deshabilitado : UrboColores.negro),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barras horizontales por categoría (boceto W4, "Reportes por categoría").
class GraficaCategorias extends StatelessWidget {
  const GraficaCategorias({super.key, required this.conteo});

  final ConteoReportes conteo;

  @override
  Widget build(BuildContext context) {
    final maximo = conteo.porCategoria.values.fold(0, (a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final c in CategoriaReporte.values)
          FilaBarra(
            inicio: IconoCategoria(categoria: c, tamano: 36),
            etiqueta: c == CategoriaReporte.otra ? 'Otras' : c.nombre,
            valor: conteo.porCategoria[c]!,
            maximo: maximo,
          ),
      ],
    );
  }
}

/// Fila con icono, etiqueta, barra proporcional y valor.
class FilaBarra extends StatelessWidget {
  const FilaBarra({super.key, required this.inicio, required this.etiqueta, required this.valor, required this.maximo});

  final Widget inicio;
  final String etiqueta;
  final int valor;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 36, child: Center(child: inicio)),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              etiqueta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Container(
              height: 18,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(color: UrboColores.bordeSuave, borderRadius: BorderRadius.circular(9)),
              child: FractionallySizedBox(
                widthFactor: maximo == 0 ? 0 : valor / maximo,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(color: UrboColores.negro, borderRadius: BorderRadius.circular(9)),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '$valor',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra segmentada por estado + leyenda con cantidad y porcentaje
/// (boceto W4, "Reportes por estado").
class GraficaEstados extends StatelessWidget {
  const GraficaEstados({super.key, required this.conteo});

  final ConteoReportes conteo;

  @override
  Widget build(BuildContext context) {
    final visibles = EstadoReporte.values.where((e) => conteo.porEstado[e]! > 0).toList();
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 22,
            child: visibles.isEmpty
                ? const ColoredBox(color: UrboColores.bordeSuave, child: SizedBox.expand())
                : Row(
                    // Sin "stretch" los segmentos (que no tienen hijo) quedarían con alto 0.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < visibles.length; i++) ...[
                        if (i > 0) const SizedBox(width: 3),
                        Expanded(
                          flex: conteo.porEstado[visibles[i]]!,
                          child: ColoredBox(color: UrboColores.deEstado(visibles[i])),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 14),
        for (final e in EstadoReporte.values) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                CircleAvatar(radius: 7, backgroundColor: UrboColores.deEstado(e)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(e.nombre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                Text(
                  '${conteo.porEstado[e]}  ·  ${conteo.porcentaje(conteo.porEstado[e]!)}%',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Divider(color: UrboColores.bordeSuave),
        ],
      ],
    );
  }
}
