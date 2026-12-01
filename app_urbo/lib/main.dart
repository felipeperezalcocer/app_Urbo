import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/navegacion.dart';
import 'app/pantallas/inicio_app.dart';
import 'app/pantallas/sistema/configuracion_pendiente_pantalla.dart';
import 'core/tema/tema.dart';
import 'firebase_options.dart';

/// Punto de entrada de la app móvil URBO (vecinos).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // La app está diseñada para usarse en vertical.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Si Firebase no está configurado, se muestra una pantalla explicativa
  // en lugar de cerrar la app con un error.
  Object? errorFirebase;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    errorFirebase = e;
  }

  runApp(UrboApp(errorFirebase: errorFirebase));
}

/// Raíz de la app: tema, idioma español y navegación.
class UrboApp extends StatelessWidget {
  const UrboApp({super.key, this.errorFirebase});

  final Object? errorFirebase;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'URBO',
      debugShowCheckedModeBanner: false,
      theme: UrboTema.claro,
      navigatorKey: navegadorKey,
      scaffoldMessengerKey: mensajeroKey,
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: errorFirebase == null ? const InicioApp() : ConfiguracionPendientePantalla(error: errorFirebase!),
    );
  }
}
