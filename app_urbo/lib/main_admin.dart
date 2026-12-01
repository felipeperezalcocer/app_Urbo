import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'admin/panel_app.dart';
import 'core/tema/tema.dart';
import 'core/widgets/mensajes.dart';
import 'firebase_options.dart';

/// Punto de entrada del panel web del comité.
///
/// Ejecutar:  flutter run -d chrome -t lib/main_admin.dart
/// Compilar:  flutter build web -t lib/main_admin.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? errorFirebase;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    errorFirebase = e;
  }

  runApp(PanelUrbo(errorFirebase: errorFirebase));
}

/// Raíz del panel: tema, idioma español y control de sesión.
class PanelUrbo extends StatelessWidget {
  const PanelUrbo({super.key, this.errorFirebase});

  final Object? errorFirebase;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'URBO · Panel del comité',
      debugShowCheckedModeBanner: false,
      theme: UrboTema.claro,
      scaffoldMessengerKey: mensajeroKey,
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: errorFirebase == null
          ? const InicioPanel()
          : Scaffold(
              body: Center(
                child: Text(
                  'No se pudo conectar con Firebase.\n'
                  'Ejecuta "flutterfire configure" incluyendo la plataforma web.\n\n$errorFirebase',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}
