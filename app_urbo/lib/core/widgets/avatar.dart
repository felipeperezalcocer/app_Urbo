import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../servicios/avatar_servicio.dart';

/// Círculo con la foto del usuario o, si no tiene, sus iniciales (ej. "FP").
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.iniciales,
    required this.radio,
    required this.fondo,
    required this.colorTexto,
    this.uid,
  });

  final String iniciales;
  final double radio;
  final Color fondo;
  final Color colorTexto;

  /// Si se indica, se muestra la foto de perfil de ese usuario (en tiempo real).
  final String? uid;

  @override
  Widget build(BuildContext context) {
    final id = uid;
    if (id == null || id.isEmpty) return _circulo(context, null);
    return ValueListenableBuilder<Uint8List?>(
      valueListenable: AvatarServicio.instancia.foto(id),
      builder: (context, foto, _) => _circulo(context, foto),
    );
  }

  Widget _circulo(BuildContext context, Uint8List? foto) {
    return Container(
      width: radio * 2,
      height: radio * 2,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
      child: foto == null
          ? Text(
              iniciales,
              style: TextStyle(color: colorTexto, fontSize: radio * 0.66, fontWeight: FontWeight.w700),
            )
          : Image.memory(
              foto,
              width: radio * 2,
              height: radio * 2,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              // Decodifica al tamaño en que se dibuja (ahorra memoria).
              cacheWidth: (radio * 2 * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
    );
  }
}
