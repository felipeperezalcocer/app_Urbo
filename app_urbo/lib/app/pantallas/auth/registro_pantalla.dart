import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/servicios/auth_servicio.dart';
import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/validadores.dart';
import '../../navegacion.dart';
import '../../../core/widgets/controles.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../../core/widgets/urbo_logo.dart';
import '../perfil/aviso_privacidad_pantalla.dart';

/// Crear cuenta de vecino (boceto 03).
class RegistroPantalla extends StatefulWidget {
  const RegistroPantalla({super.key});

  @override
  State<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends State<RegistroPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellidos = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _aceptaAviso = false;
  bool _cargando = false;

  @override
  void dispose() {
    for (final c in [_nombre, _apellidos, _correo, _contrasena, _confirmacion]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Valida y crea la cuenta. Al terminar, la sesión se inicia sola y
  /// [InicioApp] cierra esta pantalla para mostrar el Inicio.
  Future<void> _crearCuenta() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    if (!_aceptaAviso) {
      mostrarMensaje('Para continuar, acepta el aviso de privacidad.');
      return;
    }
    setState(() => _cargando = true);
    try {
      await AuthServicio.instancia.registrar(
        nombre: _nombre.text,
        apellidos: _apellidos.text,
        correo: _correo.text,
        contrasena: _contrasena.text,
      );
      TextInput.finishAutofillContext();
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
      if (mounted) setState(() => _cargando = false);
    }
  }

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
              const ColoredBox(
                color: UrboColores.negro,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 56,
                        // Ancho completo: sin esto el Stack mide lo mismo que el
                        // texto «URBO» y el logo (left: 20) queda encima de él.
                        width: double.infinity,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(left: 20, child: UrboLogo(tamano: 34)),
                            Text(
                              'URBO',
                              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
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
                          'Crear cuenta',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: UrboColores.negro),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Regístrate para reportar problemas en tu colonia',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: UrboColores.textoSecundario),
                        ),
                        const SizedBox(height: 22),
                        CampoTexto(
                          etiqueta: 'Nombre(s)',
                          controlador: _nombre,
                          pista: 'Ej. Felipe',
                          capitalizacion: TextCapitalization.words,
                          accionTeclado: TextInputAction.next,
                          autocompletar: const [AutofillHints.givenName],
                          validador: (v) => Validadores.nombre(v),
                        ),
                        const SizedBox(height: 14),
                        CampoTexto(
                          etiqueta: 'Apellidos',
                          controlador: _apellidos,
                          pista: 'Ej. Pérez Aguilar',
                          capitalizacion: TextCapitalization.words,
                          accionTeclado: TextInputAction.next,
                          autocompletar: const [AutofillHints.familyName],
                          validador: (v) => Validadores.nombre(v, campo: 'Los apellidos'),
                        ),
                        const SizedBox(height: 14),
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
                        const SizedBox(height: 14),
                        CampoTexto(
                          etiqueta: 'Contraseña',
                          controlador: _contrasena,
                          pista: 'Mínimo ${Validadores.minContrasena} caracteres',
                          icono: Icons.lock_outline_rounded,
                          esContrasena: true,
                          accionTeclado: TextInputAction.next,
                          autocompletar: const [AutofillHints.newPassword],
                          validador: Validadores.contrasena,
                        ),
                        const SizedBox(height: 14),
                        CampoTexto(
                          etiqueta: 'Confirmar contraseña',
                          controlador: _confirmacion,
                          pista: 'Repite tu contraseña',
                          icono: Icons.lock_outline_rounded,
                          esContrasena: true,
                          accionTeclado: TextInputAction.done,
                          alEnviar: (_) => _crearCuenta(),
                          validador: (v) => Validadores.confirmarContrasena(v, _contrasena.text),
                        ),
                        const SizedBox(height: 22),
                        _CasillaAviso(
                          marcada: _aceptaAviso,
                          alCambiar: () => setState(() => _aceptaAviso = !_aceptaAviso),
                        ),
                        const SizedBox(height: 16),
                        BotonUrbo(texto: 'Crear cuenta', cargando: _cargando, alPresionar: _crearCuenta),
                        const SizedBox(height: 22),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              '¿Ya tienes cuenta? ',
                              style: TextStyle(fontSize: 14, color: UrboColores.textoSecundario),
                            ),
                            EnlaceTexto(texto: 'Inicia sesión', alTocar: () => Navigator.of(context).pop()),
                          ],
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Tu cuenta se crea automáticamente con el rol Vecino.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: UrboColores.textoTenue),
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

/// Casilla "Acepto el aviso de privacidad" con enlace al aviso.
class _CasillaAviso extends StatelessWidget {
  const _CasillaAviso({required this.marcada, required this.alCambiar});

  final bool marcada;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: alCambiar,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: marcada ? UrboColores.negro : Colors.white,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: marcada ? UrboColores.negro : const Color(0xFFC4C4C4), width: 1.5),
              ),
              child: marcada ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: alCambiar,
          child: const Text('Acepto el ', style: TextStyle(fontSize: 13, color: UrboColores.textoSecundario)),
        ),
        EnlaceTexto(
          texto: 'aviso de privacidad',
          tamano: 13,
          alTocar: () => abrir(context, const AvisoPrivacidadPantalla()),
        ),
      ],
    );
  }
}
