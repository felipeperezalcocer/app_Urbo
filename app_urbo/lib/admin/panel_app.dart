import 'package:flutter/material.dart';

import '../core/modelos/usuario.dart';
import '../core/servicios/auth_servicio.dart';
import '../core/servicios/avatar_servicio.dart';
import '../core/servicios/sesion.dart';
import '../core/tema/colores.dart';
import '../core/widgets/controles.dart';
import '../core/widgets/estados.dart';
import '../core/widgets/mensajes.dart';
import '../core/widgets/urbo_logo.dart';
import 'datos_panel.dart';
import 'pantallas/duplicados_pagina.dart';
import 'pantallas/login_panel.dart';
import 'pantallas/reportes_pagina.dart';
import 'pantallas/resumen_pagina.dart';
import 'pantallas/usuarios_pagina.dart';
import 'widgets/barra_lateral.dart';

/// Decide qué mostrar según la sesión: carga → acceso del comité → panel.
class InicioPanel extends StatefulWidget {
  const InicioPanel({super.key});

  @override
  State<InicioPanel> createState() => _InicioPanelState();
}

class _InicioPanelState extends State<InicioPanel> {
  final _sesion = Sesion.instancia;
  late EstadoSesion _estadoAnterior = _sesion.estado;

  @override
  void initState() {
    super.initState();
    _sesion.addListener(_alCambiarSesion);
    _sesion.iniciar(
      ConfigSesion(
        rolPermitido: RolUsuario.administrador,
        avisoRolIncorrecto: 'Esta cuenta es de vecino. Los vecinos usan la app móvil URBO.',
        avisoSinPerfil:
            'Esta cuenta no tiene un perfil de administrador. Pide que la registren en Firebase '
            '(colección "usuarios" con rol "administrador").',
        alActivar: (_) => DatosPanel.instancia.iniciar(),
      ),
    );
  }

  @override
  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  void _alCambiarSesion() {
    final estado = _sesion.estado;
    if (estado != _estadoAnterior) {
      _estadoAnterior = estado;
      if (estado != EstadoSesion.activa) {
        DatosPanel.instancia.detener();
        AvatarServicio.instancia.limpiar();
      }
      if (estado == EstadoSesion.sinSesion) {
        final aviso = _sesion.tomarAviso();
        if (aviso != null) mostrarMensaje(aviso);
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return switch (_sesion.estado) {
      EstadoSesion.cargando => const _Cargando(),
      EstadoSesion.sinSesion => const LoginPanel(),
      EstadoSesion.activa => const EstructuraPanel(),
      EstadoSesion.problemaPerfil => _ProblemaPerfil(mensaje: _sesion.problema ?? ''),
    };
  }
}

/// Panel con menú lateral y la página de la sección elegida.
/// En pantallas angostas el menú se convierte en un cajón deslizable.
class EstructuraPanel extends StatefulWidget {
  const EstructuraPanel({super.key});

  @override
  State<EstructuraPanel> createState() => _EstructuraPanelState();
}

class _EstructuraPanelState extends State<EstructuraPanel> {
  SeccionPanel _seccion = SeccionPanel.reportes;

  /// Ancho mínimo para mostrar el menú siempre visible.
  static const _anchoMenuFijo = 1000.0;

  Widget get _pagina => ListenableBuilder(
    listenable: DatosPanel.instancia,
    builder: (context, _) {
      final datos = DatosPanel.instancia;
      if (datos.error != null) {
        return Center(
          child: EstadoVacio(
            icono: Icons.cloud_off_rounded,
            titulo: 'No se pudieron cargar los datos',
            mensaje: datos.error,
          ),
        );
      }
      if (datos.reportes == null || datos.usuarios == null) return const Cargando();
      return switch (_seccion) {
        SeccionPanel.reportes => const ReportesPagina(),
        SeccionPanel.duplicados => const DuplicadosPagina(),
        SeccionPanel.usuarios => const UsuariosPagina(),
        SeccionPanel.resumen => const ResumenPagina(),
      };
    },
  );

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    if (ancho >= _anchoMenuFijo) {
      return Scaffold(
        body: Row(
          children: [
            BarraLateral(seccion: _seccion, alElegir: (s) => setState(() => _seccion = s)),
            Expanded(child: _pagina),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: UrboColores.negro,
        foregroundColor: Colors.white,
        title: Text(_seccion.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      drawer: Drawer(
        width: BarraLateral.ancho,
        backgroundColor: UrboColores.negro,
        shape: const RoundedRectangleBorder(),
        child: Builder(
          builder: (contexto) => BarraLateral(
            seccion: _seccion,
            alElegir: (s) {
              Navigator.of(contexto).pop();
              setState(() => _seccion = s);
            },
          ),
        ),
      ),
      body: _pagina,
    );
  }
}

/// Contenedor desplazable con los márgenes de las páginas del panel.
class ContenidoPagina extends StatelessWidget {
  const ContenidoPagina({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final margen = ancho >= 1000 ? 40.0 : 20.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margen, ancho >= 1000 ? 44 : 24, margen, 40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: UrboColores.negro,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UrboLogo(tamano: 72),
          SizedBox(height: 24),
          SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
        ],
      ),
    ),
  );
}

class _ProblemaPerfil extends StatelessWidget {
  const _ProblemaPerfil({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_outlined, size: 48, color: UrboColores.textoSecundario),
                const SizedBox(height: 16),
                const Text('No se pudo abrir el panel', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  mensaje,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.4, color: UrboColores.textoSecundario),
                ),
                const SizedBox(height: 24),
                BotonUrbo(
                  texto: 'Cerrar sesión',
                  tipo: TipoBoton.peligro,
                  icono: Icons.logout_rounded,
                  alPresionar: AuthServicio.instancia.cerrarSesion,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
