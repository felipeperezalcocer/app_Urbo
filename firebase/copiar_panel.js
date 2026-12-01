/**
 * Copia el panel web ya compilado (app_urbo/build/web) a firebase/public.
 *
 * Firebase Hosting solo publica carpetas que estén dentro de este directorio
 * (firebase/), así que `firebase deploy --only hosting` ejecuta este archivo
 * automáticamente antes de publicar (ver "predeploy" en firebase.json).
 *
 * Si el panel no se ha compilado, detiene la publicación para no subir una
 * carpeta vacía.
 */
const fs = require("fs");
const path = require("path");

const origen = path.join(__dirname, "..", "app_urbo", "build", "web");
const destino = path.join(__dirname, "public");

if (!fs.existsSync(path.join(origen, "index.html"))) {
  console.error(
    "No se encontró el panel compilado en app_urbo/build/web.\n" +
      "Compílalo primero desde app_urbo:  flutter build web -t lib/main_admin.dart",
  );
  process.exit(1);
}

// Se borra la copia anterior para no publicar archivos viejos.
fs.rmSync(destino, { recursive: true, force: true });
fs.cpSync(origen, destino, { recursive: true });
console.log("Panel web copiado a firebase/public.");
// Nota: el plan Spark de Firebase prohíbe publicar archivos .apk en Hosting,
// por eso el APK de la app de vecinos se distribuye por otro medio.
