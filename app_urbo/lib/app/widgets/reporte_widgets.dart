import 'package:flutter/material.dart';

import '../../core/modelos/reporte.dart';
import '../../core/tema/colores.dart';
import '../../core/tema/iconos.dart';
import '../../core/utilidades/formato_fecha.dart';
import '../../core/widgets/categoria_estado.dart';

// Icono de categoría y etiqueta de estado viven en core (los usa también el panel web).
export '../../core/widgets/categoria_estado.dart';

/// Tarjeta de un reporte en las listas (Inicio, Mis reportes, búsqueda).
class TarjetaReporte extends StatelessWidget {
  const TarjetaReporte({super.key, required this.reporte, required this.alTocar, this.conFlecha = false});

  final Reporte reporte;
  final VoidCallback alTocar;

  /// Muestra la flecha ">" a la derecha (como en "Mis reportes").
  final bool conFlecha;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: UrboColores.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconoCategoria(categoria: reporte.categoria),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            reporte.titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: UrboColores.negro),
                          ),
                        ),
                        const SizedBox(width: 8),
                        EtiquetaEstado(estado: reporte.estado),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 14, color: UrboColores.textoTenue),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${reporte.ubicacionCorta} · ${FormatoFecha.fecha(reporte.fechaCreacion)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (conFlecha) ...[
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: UrboColores.textoTenue, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de chips con iconos para filtrar por categoría (Todos, Baches, Luz...).
/// Usa los mismos dibujos que las tarjetas; al mantener presionado un chip se
/// muestra su nombre. `null` representa "Todos".
class FiltrosCategoria extends StatelessWidget {
  const FiltrosCategoria({super.key, required this.seleccion, required this.alCambiar});

  final CategoriaReporte? seleccion;
  final ValueChanged<CategoriaReporte?> alCambiar;

  @override
  Widget build(BuildContext context) {
    final opciones = <CategoriaReporte?>[null, ...CategoriaReporte.values];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: opciones.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final opcion = opciones[i];
          final activo = opcion == seleccion;
          final color = activo ? Colors.white : UrboColores.negro;
          final nombre = opcion?.nombreCorto ?? 'Todos';
          return Tooltip(
            message: nombre,
            // El nombre ya lo anuncia Semantics; así no se repite dos veces.
            excludeFromSemantics: true,
            child: Semantics(
              button: true,
              selected: activo,
              label: 'Filtrar: $nombre',
              child: Material(
                color: activo ? UrboColores.negro : Colors.white,
                shape: StadiumBorder(side: BorderSide(color: activo ? UrboColores.negro : UrboColores.borde)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => alCambiar(opcion),
                  child: SizedBox(
                    width: 58,
                    child: Center(
                      child: opcion == null
                          ? IconoArchivo(
                              ruta: UrboIconos.todos,
                              tamano: 23,
                              color: color,
                              respaldo: Icon(Icons.grid_view_rounded, size: 23, color: color),
                            )
                          : GlifoCategoria(categoria: opcion, tamano: 23, color: color),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
