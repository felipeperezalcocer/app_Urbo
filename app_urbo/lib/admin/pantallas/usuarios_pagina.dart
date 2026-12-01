import 'package:flutter/material.dart';

import '../../core/modelos/usuario.dart';
import '../../core/servicios/resumen_mensual.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/texto.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/estados.dart';
import '../datos_panel.dart';
import '../panel_app.dart';
import '../widgets/componentes.dart';

/// Resumen general de la plataforma y lista de usuarios (boceto W4).
class UsuariosPagina extends StatefulWidget {
  const UsuariosPagina({super.key});

  @override
  State<UsuariosPagina> createState() => _UsuariosPaginaState();
}

class _UsuariosPaginaState extends State<UsuariosPagina> {
  static const _porPagina = 8;

  final _datos = DatosPanel.instancia;
  String _busqueda = '';
  int _pagina = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _datos,
      builder: (context, _) {
        final usuarios = _datos.usuarios ?? const <Usuario>[];
        final reportes = _datos.reportes ?? const [];
        final vecinos = usuarios.where((u) => u.rol == RolUsuario.vecino).toList();
        final admins = usuarios.where((u) => u.rol == RolUsuario.administrador).toList();
        final conteo = ConteoReportes.de(reportes);
        final haceUnaSemana = DateTime.now().subtract(const Duration(days: 7));
        final vecinosSemana = vecinos.where((u) => u.fechaRegistro?.isAfter(haceUnaSemana) ?? false).length;
        final reportesSemana = reportes.where((r) => r.fechaCreacion.isAfter(haceUnaSemana)).length;
        final coloniaComite = admins.map((a) => a.colonia).firstWhere((c) => c.isNotEmpty, orElse: () => '');

        // Búsqueda por nombre o correo, sin importar acentos.
        final consulta = Texto.normalizar(_busqueda.trim());
        final filtrados = consulta.isEmpty
            ? usuarios
            : usuarios.where((u) => Texto.normalizar('${u.nombreCompleto} ${u.correo}').contains(consulta)).toList();
        final totalPaginas = (filtrados.length / _porPagina).ceil();
        final pagina = totalPaginas == 0 ? 0 : _pagina.clamp(0, totalPaginas - 1);
        final visibles = filtrados.skip(pagina * _porPagina).take(_porPagina).toList();

        return ContenidoPagina(
          children: [
            const EncabezadoPagina(
              titulo: 'Usuarios y estadísticas',
              subtitulo: 'Resumen general de la plataforma y vecinos registrados',
            ),
            const SizedBox(height: 28),
            FilaTarjetas(
              children: [
                TarjetaIndicador(
                  etiqueta: 'Vecinos registrados',
                  valor: '${vecinos.length}',
                  detalle: '+$vecinosSemana esta semana',
                  icono: Icons.group_outlined,
                ),
                TarjetaIndicador(
                  etiqueta: 'Reportes emitidos',
                  valor: '${conteo.total}',
                  detalle: '+$reportesSemana esta semana',
                  icono: Icons.format_list_bulleted_rounded,
                ),
                TarjetaIndicador(
                  etiqueta: 'Resueltos',
                  valor: '${conteo.resueltos}',
                  detalle: '${conteo.porcentaje(conteo.resueltos)}% del total',
                  icono: Icons.check_rounded,
                  fondoIcono: UrboColores.resueltoSuave,
                  colorIcono: UrboColores.resueltoTexto,
                ),
                TarjetaIndicador(
                  etiqueta: 'Administradores',
                  valor: '${admins.length}',
                  detalle: coloniaComite.isEmpty ? 'Comité vecinal' : 'Comité $coloniaComite',
                  icono: Icons.person_outline_rounded,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _Graficas(conteo: conteo),
            const SizedBox(height: 24),
            TarjetaPanel(
              relleno: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 12,
                      children: [
                        const Text('Usuarios registrados', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        CampoBusqueda(
                          pista: 'Buscar por nombre o correo',
                          ancho: 300,
                          alto: 40,
                          alCambiar: (v) => setState(() {
                            _busqueda = v;
                            _pagina = 0;
                          }),
                        ),
                      ],
                    ),
                  ),
                  _TablaUsuarios(usuarios: visibles),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Mostrando ${visibles.length} de ${filtrados.length} usuarios '
                            '(${vecinos.length} vecinos y ${admins.length} administradores)',
                            style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                          ),
                        ),
                        Paginacion(
                          pagina: pagina,
                          totalPaginas: totalPaginas,
                          alCambiar: (p) => setState(() => _pagina = p),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Gráficas "por categoría" y "por estado", lado a lado o una bajo otra.
class _Graficas extends StatelessWidget {
  const _Graficas({required this.conteo});

  final ConteoReportes conteo;

  @override
  Widget build(BuildContext context) {
    final otras = conteo.otrasCategorias.map((e) => e.key.toLowerCase()).join(', ');
    final categorias = TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Reportes por categoría', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            otras.isEmpty ? 'Total: ${conteo.total}' : 'Total: ${conteo.total} · “Otras” incluye $otras',
            style: const TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 14),
          GraficaCategorias(conteo: conteo),
        ],
      ),
    );
    final estados = TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Reportes por estado', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Avance de atención del comité',
            style: TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 20),
          GraficaEstados(conteo: conteo),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 1000
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: categorias),
                  const SizedBox(width: 24),
                  Expanded(child: estados),
                ],
              ),
            )
          : Column(children: [categorias, const SizedBox(height: 24), estados]),
    );
  }
}

class _TablaUsuarios extends StatelessWidget {
  const _TablaUsuarios({required this.usuarios});

  final List<Usuario> usuarios;

  static const _encabezado = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: UrboColores.textoSecundario);
  static const _anchoMinimo = 760.0;

  /// Columnas: nombre (30) · correo (30) · rol (18) · reportes (12).
  Widget _fila(List<Widget> celdas, double alto) => SizedBox(
    height: alto,
    child: Row(
      children: [
        const SizedBox(width: 24),
        Expanded(flex: 30, child: celdas[0]),
        Expanded(flex: 30, child: celdas[1]),
        Expanded(flex: 18, child: celdas[2]),
        Expanded(flex: 12, child: celdas[3]),
        const SizedBox(width: 24),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tabla = Column(
      children: [
        ColoredBox(
          color: const Color(0xFFFAFAFA),
          child: _fila(const [
            Text('Nombre completo', style: _encabezado),
            Text('Correo electrónico', style: _encabezado),
            Text('Rol', style: _encabezado),
            Text('Reportes emitidos', style: _encabezado),
          ], 40),
        ),
        if (usuarios.isEmpty)
          const EstadoVacio(icono: Icons.person_search_outlined, titulo: 'Sin usuarios que coincidan')
        else
          for (final u in usuarios)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: UrboColores.bordeSuave)),
              ),
              child: _fila([
                Row(
                  children: [
                    Avatar(
                      uid: u.uid,
                      iniciales: u.iniciales,
                      radio: 16,
                      fondo: u.rol == RolUsuario.administrador ? UrboColores.negro : const Color(0xFFE6E6E6),
                      colorTexto: u.rol == RolUsuario.administrador ? Colors.white : UrboColores.negro,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        u.nombreCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                Text(
                  u.correo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, color: UrboColores.textoSecundario),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: u.rol == RolUsuario.administrador ? UrboColores.negro : UrboColores.grisAviso,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      u.rol.nombre,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: u.rol == RolUsuario.administrador ? Colors.white : UrboColores.negro,
                      ),
                    ),
                  ),
                ),
                Text(
                  u.rol == RolUsuario.administrador ? '—' : '${u.reportesEmitidos}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ], 52),
            ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= _anchoMinimo
          ? tabla
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: _anchoMinimo, child: tabla),
            ),
    );
  }
}
