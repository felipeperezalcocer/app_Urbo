# URBO — App de vecinos y panel del comité

Reporta, da seguimiento y mejora tu colonia. Flutter + Firebase (proyecto `app-urbo`).

Un solo proyecto con dos puntos de entrada:

| Qué | Archivo | Plataforma |
|---|---|---|
| App móvil (vecinos) | `lib/main.dart` | Android / iOS |
| Panel del comité (administradores) | `lib/main_admin.dart` | Web |

Cada uno incluye solo el código que usa: lo del panel (PDF, descargas) no aumenta el peso de la app.

## Comandos

```
# App móvil (con un teléfono Android conectado o un emulador abierto)
flutter run

# Panel web en Chrome
flutter run -d chrome -t lib/main_admin.dart

# Pruebas de la lógica
flutter test

# Compilar
flutter build apk --split-per-abi                      # APK para instalar directo
flutter build appbundle --obfuscate --split-debug-info=build/simbolos   # Play Store
flutter build web -t lib/main_admin.dart               # panel web → build/web
```

### Publicar el panel en internet (Firebase Hosting, gratis)

```
flutter build web -t lib/main_admin.dart
cd ../firebase
firebase deploy --only hosting
```

Queda en `https://app-urbo.web.app`.

Firebase Hosting solo publica carpetas que estén dentro de `firebase/`. Por eso, antes de publicar,
`firebase deploy` ejecuta `firebase/copiar_panel.js` (paso `predeploy` de `firebase.json`), que copia
`app_urbo/build/web` a `firebase/public`. Si el panel no está compilado, la publicación se detiene.

## Estructura

```
app_Urbo/
├── app_urbo/
│   ├── assets/images/        ← logo e icono de la app (ver "Cambiar el logo")
│   ├── assets/iconos/        ← iconos de categorías y menú (ver "Cambiar los iconos")
│   ├── lib/
│   │   ├── main.dart         ← entrada de la app móvil
│   │   ├── main_admin.dart   ← entrada del panel web
│   │   ├── core/             ← compartido: modelos, servicios, tema, widgets
│   │   ├── app/              ← solo app móvil
│   │   └── admin/            ← solo panel web
│   └── test/
└── firebase/                 ← reglas de seguridad, hosting y Cloud Function (push)
```

## Ubicación de los reportes (mapa)

Al crear un reporte, el vecino escribe **calle, número, colonia, C.P. y municipio**, marca el **punto exacto en
el mapa** y escribe una **descripción** del problema. El punto se puede marcar de tres formas:

- Tocando el mapa (pantalla completa, con zoom).
- **Mi ubicación**: usa el GPS una sola vez (pide permiso al vecino).
- **Buscar dirección**: coloca el pin según lo escrito en los campos.

El comité ve el punto en el detalle del reporte del panel, con el botón **Abrir en Google Maps**.
Los duplicados también usan la distancia: dos reportes de la misma categoría a menos de 75 m se marcan como
posibles duplicados, y a más de 300 m nunca.

- El mapa es **OpenStreetMap** (`flutter_map`): gratis, sin clave de API.
- La conversión dirección ↔ punto usa **Nominatim** (OpenStreetMap). Su política permite hasta 1 consulta por
  segundo; la app solo consulta cuando el vecino toca un botón o el mapa. Si el uso crece mucho, conviene
  contratar un servicio de geocodificación propio (se cambia en `lib/core/servicios/geocodificacion.dart`).

## Foto de perfil

En **Mi perfil** el vecino toca su foto para tomar una, elegirla de la galería o quitarla. La imagen se reduce
a 400 px (~30 KB) y se guarda en Firestore (`avatares/{uid}`), no en Firebase Storage, porque Storage exige el
plan de pago Blaze en proyectos nuevos. Solo la ven su dueño y el comité.

## Panel del comité

| Sección | Qué hace |
|---|---|
| **Reportes** (W2) | Indicadores, filtros por categoría/estado, búsqueda, orden, paginación. Selecciona varios para cambiar su estado o eliminarlos de una vez. El estado también se cambia directo en la tabla. |
| **Detalle** (W3) | Panel lateral: datos, correo de quien reportó, cambio de estado, eliminar y archivar (solo resueltos). |
| **Duplicados** | Reportes de la misma categoría con título o dirección muy parecidos, junto al original. "Eliminar duplicado" avisa al vecino y lo manda al reporte original; "No es duplicado" descarta la alerta. |
| **Usuarios y estadísticas** (W4) | Totales, gráficas por categoría y estado, y la lista de usuarios. |
| **Resumen mensual** | Dashboard del mes (comparación con el mes anterior, tiempo promedio de solución, gráficas por estado, categoría, semana y colonia) y **Descargar PDF**. |

Todo se actualiza **en tiempo real**. Cada cambio de estado o eliminación crea una notificación para el vecino
(se ve en la app y, si la Cloud Function está publicada, llega como push).

Los reportes **archivados** salen de la lista de trabajo; se consultan con el filtro *Estado: Archivados*.

## Crear una cuenta de administrador

1. Firebase → **Authentication → Usuarios → Agregar usuario** (correo y contraseña). Copia el **UID**.
2. **Firestore → colección `usuarios` → Agregar documento** con ID = el UID y campos (todos *string*):
   `nombre`, `apellidos`, `correo`, `rol` = `administrador`, y opcional `colonia` (ej. `Col. Centro`).

Los vecinos se registran solos en la app. Cada lado rechaza al rol contrario:
un vecino no entra al panel y un administrador no entra a la app.

## Cambiar el logo

Reemplaza estos archivos **con el mismo nombre**:

| Archivo | Dónde se usa |
|---|---|
| `assets/images/logo_urbo.png` | App, panel y PDF. PNG 512×512 con fondo transparente (se pinta de blanco o negro automáticamente). |
| `assets/images/icono_app.png` | Icono del teléfono y favicon del panel. 1024×1024, logo blanco sobre `#1C1C1C`. |
| `assets/images/icono_app_foreground.png` | Icono adaptable de Android: solo el logo, fondo transparente, ~30 % de margen. |

Después ejecuta `dart run flutter_launcher_icons`. El widget del logo está en `lib/core/widgets/urbo_logo.dart`.

## Cambiar los iconos

Los iconos de categorías y de la barra inferior están en `assets/iconos/`. Reemplaza el archivo **con el mismo
nombre** y vuelve a compilar (`flutter run` o `flutter build apk`). No hay que tocar código.

| Archivo | Dónde se ve |
|---|---|
| `todos.png` | Filtro "Todos" (Inicio y Ver todos) |
| `baches.png` | Filtro, tarjetas de reportes y panel web (Baches) |
| `luz.png` | Filtro, tarjetas y panel (Postes sin luz) |
| `agua.png` | Filtro, tarjetas y panel (Falta de agua) |
| `otras.png` | Filtro, tarjetas y panel (Otra categoría) |
| `inicio.png`, `mis_reportes.png`, `avisos.png`, `perfil.png` | Barra de menú inferior de Inicio |

Formato (Photoshop):

- **Lienzo de 192 × 192 px**, 72 ppp, fondo **transparente**.
- Dibujo dentro de un área de **160 × 160 px** centrada (16 px de margen por lado).
- **Un solo color**, el que sea (negro es cómodo para editar): la app lo pinta de blanco o negro según el fondo.
  Solo importa la silueta; los degradados y colores se pierden.
- Trazos de al menos **14–16 px** de grosor: el icono se ve a unos 24 px en pantalla.
- Exportar como **PNG-24 con transparencia** (Archivo → Exportar → Exportar como → PNG).

Si un archivo falta o está dañado, la app muestra el icono original dibujado en el código.
Las rutas se definen en `lib/core/tema/iconos.dart`.

## Notificaciones push (opcional)

Las notificaciones dentro de la app funcionan siempre. Para que lleguen al teléfono con la app cerrada
se publica la Cloud Function (requiere el plan **Blaze**, con cuota gratuita):

```
cd firebase/functions && npm install && cd ..
firebase deploy --only functions
```

En iOS además hay que subir la clave APNs en *Configuración del proyecto → Cloud Messaging*.

## Reglas de seguridad

Están en `firebase/firestore.rules` y ya se publicaron. Si las cambias: `cd firebase && firebase deploy --only firestore`.
La app y el panel no necesitan índices compuestos.

## Datos en Firestore

- **`usuarios/{uid}`**: `nombre`, `apellidos`, `correo`, `rol`, `colonia`, `notificacionesActivas`,
  `reportesEmitidos`, `fcmTokens`, `fechaRegistro`.
- **`reportes/{id}`**: `titulo`, `categoria` (`baches`|`postes_sin_luz`|`falta_de_agua`|`otra`),
  `categoriaPersonalizada`, `direccion` (en una línea), `calle`, `numero`, `colonia`, `codigoPostal`,
  `municipio`, `descripcion`, `ubicacion` (punto geográfico), `estado`
  (`pendiente`|`en_proceso`|`resuelto`), `autorId`, `autorNombre`, `fechaCreacion`, `fechaEnProceso`,
  `fechaResuelto`, `archivado`, `noDuplicado`.
- **`avatares/{uid}`**: `foto` (bytes JPEG), `actualizado`.
- **`usuarios/{uid}/notificaciones/{id}`**: `tipo`, `titulo`, `mensaje`, `reporteId`, `leida`, `fecha`.

## Optimización de peso

- Sin paquetes de gráficas, iconos ni fuentes: se dibujan con Flutter y se usa la fuente del sistema.
- Fechas en español sin `intl`; el PDF usa las fuentes estándar (no incrusta archivos).
- R8 elimina código y recursos sin usar en Android.
- Lecturas mínimas: conteos con `count()` en la app; el panel lee cada documento una sola vez y calcula
  filtros, estadísticas y resúmenes en memoria.

## Pendientes antes de publicar

- Completar y revisar con un abogado el **aviso de privacidad**: al inicio de
  `lib/app/pantallas/perfil/aviso_privacidad_pantalla.dart` están el responsable, el domicilio y el **correo de
  contacto** (ahora dice `[correo de contacto de ComunIT]`).
- Google Play exige que las apps con registro permitan **eliminar la cuenta** desde la app; hoy se pide por correo.
- Reemplazar el logo e iconos provisionales.
- Configurar la firma de release de Android (`android/app/build.gradle.kts`).
