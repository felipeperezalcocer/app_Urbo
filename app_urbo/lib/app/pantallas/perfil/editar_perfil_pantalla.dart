import 'package:flutter/material.dart';

import '../../../core/servicios/auth_servicio.dart';
import '../../../core/servicios/sesion.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/validadores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/pantalla_hoja.dart';

/// Editar nombre y apellidos del vecino.
class EditarPerfilPantalla extends StatefulWidget {
  const EditarPerfilPantalla({super.key});

  @override
  State<EditarPerfilPantalla> createState() => _EditarPerfilPantallaState();
}

class _EditarPerfilPantallaState extends State<EditarPerfilPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _usuario = Sesion.instancia.usuario!;
  late final _nombre = TextEditingController(text: _usuario.nombre);
  late final _apellidos = TextEditingController(text: _usuario.apellidos);
  late final _correo = TextEditingController(text: _usuario.correo);
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _apellidos.dispose();
    _correo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final confirmado = await AuthServicio.instancia.actualizarPerfil(_usuario.uid, _nombre.text, _apellidos.text);
      mostrarMensaje(
        confirmado ? 'Datos actualizados.' : 'Conexión lenta o sin internet: los cambios se guardarán automáticamente.',
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Datos personales',
      pie: BotonUrbo(texto: 'Guardar cambios', cargando: _guardando, alPresionar: _guardar),
      cuerpo: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            CampoTexto(
              etiqueta: 'Nombre(s)',
              controlador: _nombre,
              capitalizacion: TextCapitalization.words,
              accionTeclado: TextInputAction.next,
              validador: (v) => Validadores.nombre(v),
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Apellidos',
              controlador: _apellidos,
              capitalizacion: TextCapitalization.words,
              accionTeclado: TextInputAction.done,
              alEnviar: (_) => _guardar(),
              validador: (v) => Validadores.nombre(v, campo: 'Los apellidos'),
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Correo electrónico',
              controlador: _correo,
              icono: Icons.mail_outline_rounded,
              habilitado: false,
            ),
            const SizedBox(height: 16),
            const AvisoInfo(
              texto:
                  'El correo es tu usuario para iniciar sesión y no se puede cambiar desde la app. '
                  'Si necesitas cambiarlo, contacta al comité.',
            ),
          ],
        ),
      ),
    );
  }
}
