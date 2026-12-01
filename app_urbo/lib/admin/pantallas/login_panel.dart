import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/servicios/auth_servicio.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/utilidades/validadores.dart';
import '../../core/widgets/controles.dart';
import '../../core/widgets/dialogo_recuperar.dart';
import '../../core/widgets/mensajes.dart';
import '../../core/widgets/urbo_logo.dart';

/// Acceso al panel del comité (boceto W1).
///
/// A la izquierda el panel de marca (se oculta en pantallas angostas) y a la
/// derecha el formulario. Solo las cuentas con rol Administrador pasan; la
/// sesión expulsa a cualquier otra con un aviso.
class LoginPanel extends StatefulWidget {
  const LoginPanel({super.key});

  @override
  State<LoginPanel> createState() => _LoginPanelState();
}

class _LoginPanelState extends State<LoginPanel> {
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

  Future<void> _ingresar() async {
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

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: Row(
        children: [
          if (ancho >= 900) SizedBox(width: ancho * 0.44, child: const _PanelMarca()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: AutofillGroup(child: _formularioAcceso(mostrarLogo: ancho < 900)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioAcceso({required bool mostrarLogo}) {
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mostrarLogo) ...[const UrboLogo(tamano: 56, color: UrboColores.negro), const SizedBox(height: 20)],
          const Text('Acceso al comité', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Ingresa con la cuenta de administrador asignada a tu comité vecinal.',
            style: TextStyle(fontSize: 15, height: 1.45, color: UrboColores.textoSecundario),
          ),
          const SizedBox(height: 28),
          CampoTexto(
            etiqueta: 'Correo electrónico',
            controlador: _correo,
            pista: 'comite@correo.com',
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
            alEnviar: (_) => _ingresar(),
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
                alTocar: () => pedirRecuperacionContrasena(context, correoInicial: _correo.text),
              ),
            ),
          ),
          const SizedBox(height: 14),
          BotonUrbo(texto: 'Ingresar al panel', cargando: _cargando, alPresionar: _ingresar),
          const SizedBox(height: 32),
          const AvisoInfo(
            texto: 'Solo las cuentas con rol Administrador pueden entrar. Los vecinos usan la app móvil.',
          ),
        ],
      ),
    );
  }
}

/// Mitad negra con el logo, el nombre del panel y un camino decorativo.
class _PanelMarca extends StatelessWidget {
  const _PanelMarca();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: UrboColores.negro,
      child: Stack(
        children: [
          const Positioned.fill(
            child: ClipRect(child: CustomPaint(painter: _CaminoDecorativo())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(96, 48, 64, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 3),
                const UrboLogo(tamano: 100),
                const SizedBox(height: 24),
                const Text(
                  'URBO',
                  style: TextStyle(color: Colors.white, fontSize: 58, fontWeight: FontWeight.w700, height: 1),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Panel del Comité Vecinal',
                  style: TextStyle(color: Color(0xFFD6D6D6), fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: const Text(
                    'Consulta los reportes de la colonia, actualiza su avance y mantén informados a los vecinos.',
                    style: TextStyle(color: UrboColores.textoTenue, fontSize: 15.5, height: 1.55),
                  ),
                ),
                const Spacer(flex: 5),
                const Text(
                  'ComunIT · Cunduacán, Tabasco',
                  style: TextStyle(color: UrboColores.textoSecundario, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Camino curvo con línea punteada en la parte baja (como el logo).
class _CaminoDecorativo extends CustomPainter {
  const _CaminoDecorativo();

  @override
  void paint(Canvas canvas, Size size) {
    // Curva del boceto (diseñada para 640×1024), escalada al tamaño real.
    final sx = size.width / 640;
    final sy = size.height / 1024;
    final camino = Path()
      ..moveTo(0, 880 * sy)
      ..cubicTo(200 * sx, 780 * sy, 420 * sx, 750 * sy, 640 * sx, 780 * sy);

    canvas.drawPath(
      camino,
      Paint()
        ..color = const Color(0xFF262626)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 84 * sy,
    );

    // Línea central punteada: se recorre el camino dibujando tramos de 18 px.
    final linea = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (final tramo in camino.computeMetrics()) {
      for (var d = 0.0; d < tramo.length; d += 34) {
        canvas.drawPath(tramo.extractPath(d, d + 18), linea);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
