import 'package:flutter/material.dart';

import '../servicios/auth_servicio.dart';
import '../tema/colores.dart';
import '../utilidades/errores.dart';
import '../utilidades/validadores.dart';
import 'controles.dart';
import 'mensajes.dart';

/// Pide el correo y envía el enlace para restablecer la contraseña.
/// Lo usan la app móvil y el panel web.
Future<void> pedirRecuperacionContrasena(BuildContext context, {String correoInicial = ''}) async {
  final enviado = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogoRecuperar(correoInicial: correoInicial),
  );
  if (enviado == true) mostrarMensaje('Te enviamos un correo para restablecer tu contraseña.');
}

/// Diálogo para pedir el correo de recuperación de contraseña.
/// Devuelve `true` si el correo se envió.
class _DialogoRecuperar extends StatefulWidget {
  const _DialogoRecuperar({required this.correoInicial});

  final String correoInicial;

  @override
  State<_DialogoRecuperar> createState() => _DialogoRecuperarState();
}

class _DialogoRecuperarState extends State<_DialogoRecuperar> {
  final _formulario = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial.trim());
  bool _enviando = false;

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await AuthServicio.instancia.enviarRecuperacion(_correo.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recuperar contraseña', style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Escribe tu correo y te enviaremos un enlace para crear una contraseña nueva.',
                  style: TextStyle(fontSize: 13.5, height: 1.4, color: UrboColores.textoSecundario),
                ),
                const SizedBox(height: 18),
                CampoTexto(
                  etiqueta: 'Correo electrónico',
                  controlador: _correo,
                  pista: 'nombre@correo.com',
                  icono: Icons.mail_outline_rounded,
                  teclado: TextInputType.emailAddress,
                  accionTeclado: TextInputAction.send,
                  alEnviar: (_) => _enviar(),
                  validador: Validadores.correo,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: BotonUrbo(
                        texto: 'Cancelar',
                        tipo: TipoBoton.contorno,
                        alto: 46,
                        alPresionar: () => Navigator.of(context).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BotonUrbo(texto: 'Enviar', alto: 46, cargando: _enviando, alPresionar: _enviar),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
