import 'package:flutter/material.dart';

import '../../../core/modelos/reporte.dart';
import '../../../core/tema/colores.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/reporte_widgets.dart';

/// Categoría elegida; [personalizada] solo aplica a "Otra categoría".
typedef SeleccionCategoria = ({CategoriaReporte categoria, String? personalizada});

/// Abre la hoja inferior para elegir categoría (boceto 06).
/// Devuelve `null` si el usuario la cierra sin elegir.
Future<SeleccionCategoria?> elegirCategoria(BuildContext context, {SeleccionCategoria? actual}) {
  return showModalBottomSheet<SeleccionCategoria>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (_) => _SelectorCategoria(actual: actual),
  );
}

class _SelectorCategoria extends StatefulWidget {
  const _SelectorCategoria({this.actual});

  final SeleccionCategoria? actual;

  @override
  State<_SelectorCategoria> createState() => _SelectorCategoriaState();
}

class _SelectorCategoriaState extends State<_SelectorCategoria> {
  late CategoriaReporte? _categoria = widget.actual?.categoria;
  late final _personalizada = TextEditingController(text: widget.actual?.personalizada ?? '');

  @override
  void dispose() {
    _personalizada.dispose();
    super.dispose();
  }

  /// "Otra categoría" requiere escribir al menos 3 letras.
  bool get _valida =>
      _categoria != null && (_categoria != CategoriaReporte.otra || _personalizada.text.trim().length >= 3);

  void _usar() => Navigator.of(context).pop((
    categoria: _categoria!,
    personalizada: _categoria == CategoriaReporte.otra ? _personalizada.text.trim() : null,
  ));

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Sube la hoja cuando aparece el teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(color: const Color(0xFFD0D0D0), borderRadius: BorderRadius.circular(3)),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Selecciona una categoría', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text(
                  'Elige una opción o escribe una nueva categoría',
                  style: TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                ),
                const SizedBox(height: 16),
                for (final categoria in CategoriaReporte.values) ...[
                  _Opcion(
                    categoria: categoria,
                    seleccionada: _categoria == categoria,
                    alTocar: () => setState(() => _categoria = categoria),
                    campoExtra: categoria == CategoriaReporte.otra && _categoria == categoria
                        ? _CampoOtra(controlador: _personalizada, alCambiar: () => setState(() {}))
                        : null,
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 10),
                BotonUrbo(texto: 'Usar esta categoría', alPresionar: _valida ? _usar : null),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una opción de la lista con icono, nombre, descripción y círculo de selección.
class _Opcion extends StatelessWidget {
  const _Opcion({required this.categoria, required this.seleccionada, required this.alTocar, this.campoExtra});

  final CategoriaReporte categoria;
  final bool seleccionada;
  final VoidCallback alTocar;
  final Widget? campoExtra;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: seleccionada ? Colors.white : UrboColores.fondo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: seleccionada ? const BorderSide(color: UrboColores.negro, width: 1.6) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            children: [
              Row(
                children: [
                  IconoCategoria(categoria: categoria, tamano: 40),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(categoria.nombre, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          categoria.descripcion,
                          style: const TextStyle(fontSize: 12.5, color: UrboColores.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                  _Radio(seleccionado: seleccionada),
                  const SizedBox(width: 3),
                ],
              ),
              if (campoExtra != null) ...[const SizedBox(height: 12), campoExtra!],
            ],
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.seleccionado});

  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: seleccionado ? UrboColores.negro : UrboColores.deshabilitado,
          width: seleccionado ? 2 : 1.6,
        ),
      ),
      alignment: Alignment.center,
      child: seleccionado
          ? Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: UrboColores.negro, shape: BoxShape.circle),
            )
          : null,
    );
  }
}

/// Campo para escribir la categoría personalizada ("Drenaje tapado").
class _CampoOtra extends StatelessWidget {
  const _CampoOtra({required this.controlador, required this.alCambiar});

  final TextEditingController controlador;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controlador,
      autofocus: controlador.text.isEmpty,
      onChanged: (_) => alCambiar(),
      maxLength: Reporte.maxCategoriaPersonalizada,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 14.5),
      decoration: InputDecoration(
        hintText: 'Escribe la categoría',
        counterText: '',
        prefixIcon: const Icon(Icons.edit_outlined, size: 20, color: UrboColores.textoSecundario),
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controlador,
            builder: (_, valor, _) => Text(
              '${valor.text.characters.length}/${Reporte.maxCategoriaPersonalizada}',
              style: const TextStyle(fontSize: 12, color: UrboColores.textoTenue),
            ),
          ),
        ),
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: UrboColores.negro, width: 1.4),
        ),
      ),
    );
  }
}
