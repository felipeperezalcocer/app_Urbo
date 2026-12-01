import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema/colores.dart';

/// Variantes visuales de [BotonUrbo].
enum TipoBoton {
  /// Negro con texto blanco (acción principal).
  principal,

  /// Blanco con borde negro (acción secundaria).
  contorno,

  /// Rojo suave con texto rojo (eliminar, cerrar sesión).
  peligro,

  /// Rojo sólido con texto blanco (confirmar eliminación).
  peligroSolido,
}

/// Botón de ancho completo con el estilo de los bocetos.
///
/// Si [alPresionar] es `null` se muestra deshabilitado (gris).
/// Si [cargando] es `true` muestra un indicador y no responde a toques.
class BotonUrbo extends StatelessWidget {
  const BotonUrbo({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.icono,
    this.tipo = TipoBoton.principal,
    this.cargando = false,
    this.alto = 52,
  });

  final String texto;
  final VoidCallback? alPresionar;
  final IconData? icono;
  final TipoBoton tipo;
  final bool cargando;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final habilitado = alPresionar != null && !cargando;
    final (fondo, letra, borde) = switch (tipo) {
      TipoBoton.principal => (UrboColores.negro, Colors.white, null),
      TipoBoton.contorno => (Colors.white, UrboColores.negro, UrboColores.negro),
      TipoBoton.peligro => (UrboColores.rojoSuave, UrboColores.rojo, null),
      TipoBoton.peligroSolido => (UrboColores.rojo, Colors.white, null),
    };
    final colorFondo = alPresionar == null ? UrboColores.deshabilitado : fondo;
    final colorTexto = alPresionar == null ? Colors.white : letra;

    return SizedBox(
      height: alto,
      width: double.infinity,
      child: Material(
        color: colorFondo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: borde == null || alPresionar == null ? BorderSide.none : BorderSide(color: borde, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: habilitado ? alPresionar : null,
          child: Center(
            child: cargando
                ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: colorTexto))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icono != null) ...[Icon(icono, color: colorTexto, size: 20), const SizedBox(width: 8)],
                      Flexible(
                        child: Text(
                          texto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colorTexto, fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Campo de formulario con etiqueta arriba, como en los bocetos.
///
/// Para contraseñas ([esContrasena]) agrega el botón del ojo para mostrarla.
/// Si se indica [maximo], muestra el contador "0/60" debajo a la derecha.
class CampoTexto extends StatefulWidget {
  const CampoTexto({
    super.key,
    required this.etiqueta,
    this.controlador,
    this.pista,
    this.icono,
    this.esContrasena = false,
    this.validador,
    this.teclado,
    this.accionTeclado,
    this.alEnviar,
    this.maximo,
    this.lineas = 1,
    this.capitalizacion = TextCapitalization.none,
    this.autocompletar,
    this.habilitado = true,
    this.alCambiar,
    this.mostrarContador = true,
    this.formatos,
  });

  final String etiqueta;
  final TextEditingController? controlador;
  final String? pista;
  final IconData? icono;
  final bool esContrasena;
  final FormFieldValidator<String>? validador;
  final TextInputType? teclado;
  final TextInputAction? accionTeclado;
  final ValueChanged<String>? alEnviar;
  final int? maximo;
  final int lineas;
  final TextCapitalization capitalizacion;
  final Iterable<String>? autocompletar;
  final bool habilitado;
  final ValueChanged<String>? alCambiar;

  /// Muestra el contador "0/60" cuando hay [maximo] (en campos cortos se oculta).
  final bool mostrarContador;

  /// Restricciones de lo que se puede escribir (ej. solo dígitos).
  final List<TextInputFormatter>? formatos;

  @override
  State<CampoTexto> createState() => _CampoTextoState();
}

class _CampoTextoState extends State<CampoTexto> {
  bool _oculto = true;

  @override
  Widget build(BuildContext context) {
    final multilinea = widget.lineas > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.etiqueta,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: UrboColores.negro),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controlador,
          validator: widget.validador,
          enabled: widget.habilitado,
          obscureText: widget.esContrasena && _oculto,
          keyboardType: multilinea ? TextInputType.multiline : widget.teclado,
          textInputAction: widget.accionTeclado,
          onFieldSubmitted: widget.alEnviar,
          onChanged: widget.alCambiar,
          textCapitalization: widget.capitalizacion,
          autofillHints: widget.autocompletar,
          minLines: widget.lineas,
          maxLines: widget.lineas,
          maxLength: widget.maximo,
          inputFormatters: widget.formatos,
          // El contador se dibuja aparte para que quede como en el boceto.
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          style: TextStyle(fontSize: 14.5, color: widget.habilitado ? UrboColores.negro : UrboColores.textoSecundario),
          decoration: InputDecoration(
            hintText: widget.pista,
            hintMaxLines: multilinea ? 3 : 1,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: multilinea ? 14 : 15),
            prefixIcon: widget.icono == null ? null : Icon(widget.icono, size: 20),
            suffixIcon: widget.esContrasena
                ? IconButton(
                    onPressed: () => setState(() => _oculto = !_oculto),
                    tooltip: _oculto ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    icon: Icon(_oculto ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                  )
                : null,
          ),
        ),
        if (widget.mostrarContador && widget.maximo != null && widget.controlador != null)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: widget.controlador!,
                builder: (_, valor, _) => Text(
                  '${valor.text.characters.length}/${widget.maximo}',
                  style: const TextStyle(fontSize: 12, color: UrboColores.textoTenue),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Texto pulsable en negritas y subrayado (ej. "Crear una cuenta").
class EnlaceTexto extends StatelessWidget {
  const EnlaceTexto({super.key, required this.texto, required this.alTocar, this.subrayado = true, this.tamano = 14});

  final String texto;
  final VoidCallback alTocar;
  final bool subrayado;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: alTocar,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: tamano,
            fontWeight: subrayado ? FontWeight.w700 : FontWeight.w600,
            color: UrboColores.negro,
            decoration: subrayado ? TextDecoration.underline : null,
          ),
        ),
      ),
    );
  }
}

/// Recuadro gris con icono para mensajes informativos.
class AvisoInfo extends StatelessWidget {
  const AvisoInfo({super.key, required this.texto, this.icono = Icons.info_outline_rounded});

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: UrboColores.grisAviso, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: UrboColores.textoSecundario),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: const TextStyle(fontSize: 12.5, height: 1.4, color: UrboColores.textoSecundario)),
          ),
        ],
      ),
    );
  }
}
