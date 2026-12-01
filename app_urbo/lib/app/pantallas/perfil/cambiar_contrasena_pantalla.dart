import 'package:flutter/material.dart';

import '../../../core/servicios/auth_servicio.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/validadores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/pantalla_hoja.dart';

/// Cambiar la contraseña (pide la actual por seguridad).
class CambiarContrasenaPantalla extends StatefulWidget {
  const CambiarContrasenaPantalla({super.key});

  @override
  State<CambiarContrasenaPantalla> createState() => _CambiarContrasenaPantallaState();
}

class _CambiarContrasenaPantallaState extends State<CambiarContrasenaPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await AuthServicio.instancia.cambiarContrasena(_actual.text, _nueva.text);
      mostrarMensaje('Tu contraseña se actualizó correctamente.');
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Cambiar contraseña',
      pie: BotonUrbo(texto: 'Actualizar contraseña', cargando: _guardando, alPresionar: _guardar),
      cuerpo: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            CampoTexto(
              etiqueta: 'Contraseña actual',
              controlador: _actual,
              icono: Icons.lock_outline_rounded,
              esContrasena: true,
              accionTeclado: TextInputAction.next,
              autocompletar: const [AutofillHints.password],
              validador: (v) => Validadores.requerido(v, campo: 'La contraseña actual'),
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Contraseña nueva',
              controlador: _nueva,
              pista: 'Mínimo ${Validadores.minContrasena} caracteres',
              icono: Icons.lock_reset_rounded,
              esContrasena: true,
              accionTeclado: TextInputAction.next,
              autocompletar: const [AutofillHints.newPassword],
              validador: (v) {
                final error = Validadores.contrasena(v);
                if (error != null) return error;
                return v == _actual.text ? 'Debe ser distinta de la actual' : null;
              },
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Confirmar contraseña nueva',
              controlador: _confirmacion,
              icono: Icons.lock_reset_rounded,
              esContrasena: true,
              accionTeclado: TextInputAction.done,
              alEnviar: (_) => _guardar(),
              validador: (v) => Validadores.confirmarContrasena(v, _nueva.text),
            ),
          ],
        ),
      ),
    );
  }
}
