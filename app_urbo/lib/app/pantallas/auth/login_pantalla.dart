import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/servicios/auth_servicio.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/validadores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../../core/widgets/dialogo_recuperar.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../../core/widgets/urbo_logo.dart';
import 'registro_pantalla.dart';

/// Inicio de sesión (boceto 02).
class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// Valida el formulario e inicia sesión. Si todo sale bien, la sesión
  /// cambia y [InicioApp] muestra automáticamente la pantalla de Inicio.
  Future<void> _iniciarSesion() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await AuthServicio.instancia.iniciarSesion(_correo.text, _contrasena.text);
      TextInput.finishAutofillContext();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _cargando = false);
    }
  }

  /// Pide el correo y envía el enlace para restablecer la contraseña.
  Future<void> _recuperarContrasena() => pedirRecuperacionContrasena(context, correoInicial: _correo.text);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloBarrasSistema,
      child: Scaffold(
        backgroundColor: UrboColores.fondo,
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
              // Parte superior negra con el nombre y el logo.
              const ColoredBox(
                color: UrboColores.negro,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      SizedBox(height: 36),
                      Text(
                        'URBO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 12),
                      UrboLogo(tamano: 84),
                      SizedBox(height: 40),
                      BordeHoja(),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: AutofillGroup(
                  child: Form(
                    key: _formulario,
                    child: Column(
                      children: [
                        const Text(
                          'Inicio de sesión',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: UrboColores.negro),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ingresa con tu correo y contraseña',
                          style: TextStyle(fontSize: 14, color: UrboColores.textoSecundario),
                        ),
                        const SizedBox(height: 26),
                        CampoTexto(
                          etiqueta: 'Correo electrónico',
                          controlador: _correo,
                          pista: 'nombre@correo.com',
                          icono: Icons.mail_outline_rounded,
                          teclado: TextInputType.emailAddress,
                          accionTeclado: TextInputAction.next,
                          autocompletar: const [AutofillHints.email],
                          validador: Validadores.correo,
                        ),
                        const SizedBox(height: 18),
                        CampoTexto(
                          etiqueta: 'Contraseña',
                          controlador: _contrasena,
                          pista: 'Tu contraseña',
                          icono: Icons.lock_outline_rounded,
                          esContrasena: true,
                          accionTeclado: TextInputAction.done,
                          autocompletar: const [AutofillHints.password],
                          alEnviar: (_) => _iniciarSesion(),
                          validador: (v) => Validadores.requerido(v, campo: 'La contraseña'),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: EnlaceTexto(
                              texto: '¿Olvidaste tu contraseña?',
                              subrayado: false,
                              tamano: 13,
                              alTocar: _recuperarContrasena,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        BotonUrbo(texto: 'Iniciar sesión', cargando: _cargando, alPresionar: _iniciarSesion),
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              '¿No tienes cuenta? ',
                              style: TextStyle(fontSize: 14, color: UrboColores.textoSecundario),
                            ),
                            EnlaceTexto(
                              texto: 'Crear una cuenta',
                              alTocar: () => abrir(context, const RegistroPantalla()),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 18),
                        const Icon(Icons.desktop_windows_outlined, size: 20, color: UrboColores.textoTenue),
                        const SizedBox(height: 8),
                        const Text(
                          '¿Eres del comité? Ingresa desde el panel web en\ntu computadora.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, height: 1.45, color: UrboColores.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
