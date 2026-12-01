import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/tema/colores.dart';
import '../../widgets/pantalla_hoja.dart';
import '../../../core/widgets/urbo_logo.dart';

/// Pantalla de carga (boceto 01): se ve mientras se revisa la sesión.
class CargaPantalla extends StatefulWidget {
  const CargaPantalla({super.key});

  @override
  State<CargaPantalla> createState() => _CargaPantallaState();
}

class _CargaPantallaState extends State<CargaPantalla> with SingleTickerProviderStateMixin {
  late final _animacion = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  /// Si la carga tarda mucho (sin internet), se muestra un aviso.
  bool _tardando = false;
  late final Timer _temporizador;

  @override
  void initState() {
    super.initState();
    _temporizador = Timer(const Duration(seconds: 8), () => setState(() => _tardando = true));
  }

  @override
  void dispose() {
    _temporizador.cancel();
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloBarrasSistema.copyWith(
        systemNavigationBarColor: UrboColores.negro,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: UrboColores.negro,
        body: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 5),
              const Text(
                'URBO',
                style: TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w700, letterSpacing: 1),
              ),
              const SizedBox(height: 14),
              const UrboLogo(tamano: 124),
              const Spacer(flex: 2),
              _PuntosCarga(animacion: _animacion),
              const SizedBox(height: 16),
              AnimatedOpacity(
                opacity: _tardando ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: const Text(
                  'Revisa tu conexión a internet…',
                  style: TextStyle(color: UrboColores.textoTenue, fontSize: 12.5),
                ),
              ),
              const Spacer(flex: 4),
              const Text(
                'Reporta, da seguimiento y mejora tu colonia',
                style: TextStyle(color: UrboColores.textoTenue, fontSize: 13),
              ),
              const SizedBox(height: 14),
              const Text(
                'ComunIT',
                style: TextStyle(color: UrboColores.textoSecundario, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tres puntos que se iluminan en secuencia.
class _PuntosCarga extends StatelessWidget {
  const _PuntosCarga({required this.animacion});

  final Animation<double> animacion;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animacion,
      builder: (_, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3.5),
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Cada punto va desfasado un tercio del ciclo.
                color: Colors.white.withValues(alpha: _opacidad((animacion.value - i / 3) % 1)),
              ),
            ),
        ],
      ),
    );
  }

  /// Opacidad entre 0.25 y 1 que sube y baja a lo largo del ciclo.
  static double _opacidad(double t) => 0.25 + 0.75 * (1 - (2 * t - 1).abs());
}
