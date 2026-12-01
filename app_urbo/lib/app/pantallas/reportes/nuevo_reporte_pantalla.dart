import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/servicios/geocodificacion.dart';
import '../../../core/servicios/reportes_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/geo.dart';
import '../../../core/widgets/controles.dart';
import '../../../core/widgets/estados.dart';
import '../../../core/widgets/mapa_ubicacion.dart';
import '../../navegacion.dart';
import '../../ubicacion_dispositivo.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../widgets/reporte_widgets.dart';
import 'reporte_enviado_pantalla.dart';
import 'selector_categoria.dart';
import 'selector_ubicacion_pantalla.dart';

/// Formulario para crear un reporte (bocetos 06 y 07).
///
/// Pide la categoría, un título, la dirección por partes, el punto exacto en
/// el mapa y una descripción del problema. El punto se puede marcar tocando el
/// mapa, con el GPS ("Mi ubicación") o buscando la dirección escrita.
class NuevoReportePantalla extends StatefulWidget {
  const NuevoReportePantalla({super.key});

  @override
  State<NuevoReportePantalla> createState() => _NuevoReportePantallaState();
}

class _NuevoReportePantallaState extends State<NuevoReportePantalla> {
  // Mínimos razonables para que el comité entienda el reporte.
  static const _minTitulo = 4;
  static const _minDescripcion = 15;

  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _calle = TextEditingController();
  final _numero = TextEditingController();
  final _colonia = TextEditingController();
  final _codigoPostal = TextEditingController();
  final _municipio = TextEditingController(text: Geo.municipioInicial);
  final _descripcion = TextEditingController();

  SeleccionCategoria? _categoria;
  Coordenadas? _ubicacion;
  bool _buscandoEnMapa = false;
  bool _localizando = false;
  bool _enviando = false;

  /// Todos los campos de texto, para escuchar cambios y liberarlos juntos.
  List<TextEditingController> get _campos => [
    _titulo,
    _calle,
    _numero,
    _colonia,
    _codigoPostal,
    _municipio,
    _descripcion,
  ];

  @override
  void initState() {
    super.initState();
    // Redibuja para habilitar/deshabilitar el botón mientras se escribe.
    for (final c in _campos) {
      c.addListener(_refrescar);
    }
  }

  @override
  void dispose() {
    for (final c in _campos) {
      c.dispose();
    }
    super.dispose();
  }

  void _refrescar() => setState(() {});

  DireccionPartes get _direccion => DireccionPartes(
    calle: _calle.text,
    numero: _numero.text,
    colonia: _colonia.text,
    codigoPostal: _codigoPostal.text,
    municipio: _municipio.text,
  );

  /// Qué falta para poder enviar (`null` si el formulario está completo).
  String? get _faltante {
    if (_categoria == null) return 'Elige una categoría';
    if (_titulo.text.trim().length < _minTitulo) return 'Escribe un título';
    if (_calle.text.trim().length < 2 || _colonia.text.trim().length < 2 || _municipio.text.trim().length < 2) {
      return 'Completa la calle, la colonia y el municipio';
    }
    if (_ubicacion == null) return 'Marca el lugar en el mapa';
    if (_descripcion.text.trim().length < _minDescripcion) return 'Describe el problema';
    return null;
  }

  bool get _tieneDatos =>
      _categoria != null ||
      _ubicacion != null ||
      [_titulo, _calle, _numero, _colonia, _codigoPostal, _descripcion].any((c) => c.text.trim().isNotEmpty);

  Future<void> _elegirCategoria() async {
    FocusScope.of(context).unfocus();
    final eleccion = await elegirCategoria(context, actual: _categoria);
    if (eleccion != null) setState(() => _categoria = eleccion);
  }

  /// Completa los campos vacíos con la dirección sugerida por el mapa.
  /// Lo que el vecino ya escribió se respeta.
  void _completarDireccion(DireccionPartes? sugerida) {
    if (sugerida == null) return;
    void llenar(TextEditingController c, String valor) {
      if (c.text.trim().isEmpty && valor.isNotEmpty) c.text = valor;
    }

    llenar(_calle, sugerida.calle);
    llenar(_numero, sugerida.numero);
    llenar(_colonia, sugerida.colonia);
    llenar(_codigoPostal, sugerida.codigoPostal);
    llenar(_municipio, sugerida.municipio);
  }

  /// Abre el mapa a pantalla completa para marcar el punto con el dedo.
  Future<void> _marcarEnMapa() async {
    FocusScope.of(context).unfocus();
    final elegida = await abrir<UbicacionElegida>(context, SelectorUbicacionPantalla(inicial: _ubicacion));
    if (elegida == null) return;
    setState(() => _ubicacion = elegida.punto);
    _completarDireccion(elegida.direccion);
  }

  /// Coloca el pin según la dirección escrita en los campos.
  Future<void> _buscarDireccionEnMapa() async {
    FocusScope.of(context).unfocus();
    if (_calle.text.trim().length < 2 || _municipio.text.trim().length < 2) {
      mostrarMensaje('Escribe al menos la calle y el municipio para buscar en el mapa.');
      return;
    }
    setState(() => _buscandoEnMapa = true);
    try {
      final punto = await Geocodificacion.instancia.buscar(_direccion);
      if (punto == null) {
        mostrarMensaje('No encontramos esa dirección. Marca el lugar tocando el mapa.');
      } else {
        setState(() => _ubicacion = punto);
        mostrarMensaje('Revisa que el pin esté en el lugar correcto; si no, toca el mapa para moverlo.');
      }
    } catch (_) {
      mostrarMensaje('No se pudo buscar la dirección. Revisa tu conexión o marca el lugar en el mapa.');
    } finally {
      if (mounted) setState(() => _buscandoEnMapa = false);
    }
  }

  /// Usa el GPS del teléfono y llena la dirección de ese punto.
  Future<void> _usarMiUbicacion() async {
    FocusScope.of(context).unfocus();
    setState(() => _localizando = true);
    try {
      final punto = await obtenerMiUbicacion();
      setState(() => _ubicacion = punto);
      try {
        _completarDireccion(await Geocodificacion.instancia.direccionDe(punto));
      } catch (_) {
        // La dirección es solo una ayuda; el punto ya quedó marcado.
      }
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _localizando = false);
    }
  }

  /// Guarda el reporte y muestra la pantalla de confirmación.
  Future<void> _enviar() async {
    final usuario = Sesion.instancia.usuario;
    final categoria = _categoria;
    final ubicacion = _ubicacion;
    if (usuario == null || categoria == null || ubicacion == null) return;
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      final resultado = await ReportesServicio.instancia.crear(
        autor: usuario,
        categoria: categoria.categoria,
        categoriaPersonalizada: categoria.personalizada,
        titulo: _titulo.text,
        direccion: _direccion,
        descripcion: _descripcion.text,
        ubicacion: ubicacion,
      );
      if (!resultado.confirmado) {
        mostrarMensaje('Conexión lenta o sin internet: tu reporte quedó guardado y se enviará automáticamente.');
      }
      if (mounted) reemplazar(context, ReporteEnviadoPantalla(reporte: resultado.reporte));
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// Si ya escribió algo, confirma antes de salir para no perder el reporte.
  Future<void> _salir() async {
    if (_tieneDatos && !_enviando) {
      final salir = await confirmar(
        context,
        titulo: '¿Descartar reporte?',
        mensaje: 'Perderás la información que escribiste.',
        textoConfirmar: 'Descartar',
        icono: Icons.edit_off_outlined,
      );
      if (!salir) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// Error si el texto tiene menos de [minimo] caracteres.
  static String? _minimo(String? valor, int minimo, String mensaje) =>
      (valor?.trim().length ?? 0) < minimo ? mensaje : null;

  @override
  Widget build(BuildContext context) {
    final faltante = _faltante;
    return PopScope(
      canPop: !_tieneDatos,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _salir();
      },
      child: PantallaHoja(
        titulo: 'Nuevo reporte',
        alRegresar: _salir,
        pie: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (faltante != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(faltante, style: const TextStyle(fontSize: 12.5, color: UrboColores.textoTenue)),
              ),
            BotonUrbo(
              texto: 'Enviar reporte',
              icono: Icons.send_outlined,
              cargando: _enviando,
              alPresionar: faltante == null ? _enviar : null,
            ),
          ],
        ),
        cuerpo: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              const Text(
                'Completa los datos de la incidencia.',
                style: TextStyle(fontSize: 14, color: UrboColores.textoSecundario),
              ),
              const SizedBox(height: 24),
              const Text('Categoría', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _CampoCategoria(seleccion: _categoria, alTocar: _elegirCategoria),
              const SizedBox(height: 22),
              CampoTexto(
                etiqueta: 'Título',
                controlador: _titulo,
                pista: 'Ej. Bache frente a la escuela',
                maximo: Reporte.maxTitulo,
                capitalizacion: TextCapitalization.sentences,
                accionTeclado: TextInputAction.next,
              ),
              const SizedBox(height: 26),
              const _TituloSeccion(
                icono: Icons.place_outlined,
                titulo: 'Ubicación del problema',
                subtitulo: 'Escribe la dirección y marca el punto exacto en el mapa.',
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: CampoTexto(
                      etiqueta: 'Calle',
                      controlador: _calle,
                      pista: 'Ej. Calle Hidalgo',
                      maximo: Reporte.maxCalle,
                      mostrarContador: false,
                      capitalizacion: TextCapitalization.words,
                      accionTeclado: TextInputAction.next,
                      autocompletar: const [AutofillHints.streetAddressLine1],
                      validador: (v) => _minimo(v, 2, 'Escribe la calle'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: CampoTexto(
                      etiqueta: 'Número',
                      controlador: _numero,
                      pista: 'S/N',
                      maximo: Reporte.maxNumero,
                      mostrarContador: false,
                      accionTeclado: TextInputAction.next,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CampoTexto(
                etiqueta: 'Colonia',
                controlador: _colonia,
                pista: 'Ej. Col. Centro',
                maximo: Reporte.maxColonia,
                mostrarContador: false,
                capitalizacion: TextCapitalization.words,
                accionTeclado: TextInputAction.next,
                validador: (v) => _minimo(v, 2, 'Escribe la colonia'),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: CampoTexto(
                      etiqueta: 'C.P.',
                      controlador: _codigoPostal,
                      pista: '86690',
                      maximo: 5,
                      mostrarContador: false,
                      teclado: TextInputType.number,
                      formatos: [FilteringTextInputFormatter.digitsOnly],
                      accionTeclado: TextInputAction.next,
                      autocompletar: const [AutofillHints.postalCode],
                      validador: (v) {
                        final cp = v?.trim() ?? '';
                        return cp.isEmpty || cp.length == 5 ? null : '5 dígitos';
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: CampoTexto(
                      etiqueta: 'Municipio',
                      controlador: _municipio,
                      maximo: Reporte.maxMunicipio,
                      mostrarContador: false,
                      capitalizacion: TextCapitalization.words,
                      accionTeclado: TextInputAction.next,
                      validador: (v) => _minimo(v, 2, 'Escribe el municipio'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _VistaMapa(ubicacion: _ubicacion, alTocar: _marcarEnMapa),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _BotonSecundario(
                      texto: 'Buscar dirección',
                      icono: Icons.travel_explore_rounded,
                      cargando: _buscandoEnMapa,
                      alTocar: _buscarDireccionEnMapa,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BotonSecundario(
                      texto: 'Mi ubicación',
                      icono: Icons.my_location_rounded,
                      cargando: _localizando,
                      alTocar: _usarMiUbicacion,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const _TituloSeccion(
                icono: Icons.edit_note_rounded,
                titulo: 'Describe el problema',
                subtitulo: 'Cuéntale al comité qué pasa y cómo es el lugar.',
              ),
              const SizedBox(height: 12),
              CampoTexto(
                etiqueta: 'Descripción',
                controlador: _descripcion,
                pista:
                    'Ej. El bache está junto a la tienda, ocupa medio carril y ya ponchó '
                    'dos llantas. Se llena de agua cuando llueve.',
                maximo: Reporte.maxDescripcion,
                lineas: 6,
                capitalizacion: TextCapitalization.sentences,
                validador: (v) => _minimo(v, _minDescripcion, 'Describe el problema con más detalle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Encabezado de una sección del formulario, con icono.
class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion({required this.icono, required this.titulo, required this.subtitulo});

  final IconData icono;
  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 22, color: UrboColores.negro),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitulo, style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Vista previa del mapa. Sin punto, invita a marcarlo; con punto, muestra
/// el pin. Al tocarla se abre el mapa a pantalla completa.
class _VistaMapa extends StatelessWidget {
  const _VistaMapa({required this.ubicacion, required this.alTocar});

  final Coordenadas? ubicacion;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final punto = ubicacion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 180,
            child: Stack(
              children: [
                // La vista previa no se mueve: así no estorba al desplazar el formulario.
                // La llave nueva recentra el mapa cuando cambia el punto.
                Positioned.fill(
                  child: MapaUbicacion(key: ValueKey(punto), punto: punto, interactivo: false),
                ),
                Positioned.fill(
                  child: Material(
                    color: punto == null ? Colors.black.withValues(alpha: 0.35) : Colors.transparent,
                    child: InkWell(
                      onTap: alTocar,
                      child: punto == null
                          ? const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add_location_alt_outlined, color: Colors.white, size: 34),
                                  SizedBox(height: 6),
                                  Text(
                                    'Toca para marcar el lugar en el mapa',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            )
                          : Align(
                              alignment: Alignment.topRight,
                              child: Container(
                                margin: const EdgeInsets.all(10),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit_location_alt_outlined, size: 16),
                                    SizedBox(width: 4),
                                    Text('Cambiar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          punto == null ? 'La ubicación en el mapa es obligatoria.' : 'Punto marcado: ${Geo.texto(punto)}',
          style: TextStyle(
            fontSize: 12,
            color: punto == null ? UrboColores.textoTenue : UrboColores.resueltoTexto,
            fontWeight: punto == null ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Botón con borde para las acciones del mapa.
class _BotonSecundario extends StatelessWidget {
  const _BotonSecundario({required this.texto, required this.icono, required this.alTocar, this.cargando = false});

  final String texto;
  final IconData icono;
  final VoidCallback alTocar;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: cargando ? null : alTocar,
      style: OutlinedButton.styleFrom(
        foregroundColor: UrboColores.negro,
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        side: const BorderSide(color: UrboColores.borde),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: cargando
          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(icono, size: 18),
      label: Text(texto, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
    );
  }
}

/// Caja que muestra la categoría elegida y abre el selector al tocarla.
class _CampoCategoria extends StatelessWidget {
  const _CampoCategoria({required this.seleccion, required this.alTocar});

  final SeleccionCategoria? seleccion;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final s = seleccion;
    final esOtra = s?.categoria == CategoriaReporte.otra;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: UrboColores.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: 12),
              if (s == null) ...[
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Selecciona una categoría',
                    style: TextStyle(fontSize: 14, color: UrboColores.textoTenue),
                  ),
                ),
              ] else ...[
                IconoCategoria(categoria: s.categoria, tamano: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    esOtra ? (s.personalizada ?? '') : s.categoria.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                if (esOtra)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: UrboColores.grisAviso, borderRadius: BorderRadius.circular(11)),
                    child: const Text(
                      'Otra categoría',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: UrboColores.textoSecundario),
                    ),
                  ),
              ],
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down_rounded, color: UrboColores.textoSecundario),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}
