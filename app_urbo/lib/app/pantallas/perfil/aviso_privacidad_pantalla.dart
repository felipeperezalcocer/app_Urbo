import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../widgets/pantalla_hoja.dart';

// ---------------------------------------------------------------------------
// DATOS DEL RESPONSABLE — complétalos antes de publicar la app.
// ---------------------------------------------------------------------------
const _responsable = 'ComunIT';
const _domicilio = 'Cunduacán, Tabasco, México';
const _correoContacto = '[correo de contacto de ComunIT]';
const _ultimaActualizacion = '29 de octubre de 2026';

/// Aviso de privacidad integral de URBO.
///
/// IMPORTANTE: es una plantilla redactada conforme a la legislación mexicana
/// de protección de datos personales en posesión de particulares. Revísala
/// con un abogado y completa los datos del responsable (arriba) antes de
/// publicar la app.
class AvisoPrivacidadPantalla extends StatelessWidget {
  const AvisoPrivacidadPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return PantallaHoja(
      titulo: 'Aviso de privacidad',
      cuerpo: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          const Text('Aviso de privacidad integral', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Última actualización: $_ultimaActualizacion',
            style: TextStyle(fontSize: 12.5, color: UrboColores.textoTenue),
          ),
          const SizedBox(height: 16),
          const _Resumen(),
          const SizedBox(height: 24),
          for (var i = 0; i < _secciones.length; i++) _Seccion(numero: i + 1, seccion: _secciones[i]),
        ],
      ),
    );
  }
}

/// Una sección del aviso: título y bloques. Cada bloque es un párrafo
/// (`String`) o una lista de viñetas (`List<String>`).
typedef _SeccionAviso = ({String titulo, List<Object> bloques});

const List<_SeccionAviso> _secciones = [
  (
    titulo: 'Identidad y domicilio del responsable',
    bloques: [
      '$_responsable, con domicilio en $_domicilio, es el responsable del uso y protección de los datos personales '
          'que proporcionas al utilizar URBO (la aplicación móvil para vecinos y el panel web del comité vecinal).',
      'Para cualquier asunto relacionado con este aviso o con tus datos personales puedes escribir a: $_correoContacto.',
    ],
  ),
  (
    titulo: 'Datos personales que recabamos',
    bloques: [
      'Recabamos únicamente los datos necesarios para que la app funcione. Según cómo la uses, son:',
      [
        'Datos de identificación y contacto: nombre(s), apellidos y correo electrónico, que proporcionas al crear tu cuenta.',
        'Credenciales de acceso: tu contraseña. Se guarda cifrada por Google Firebase Authentication; ni ComunIT ni el comité pueden verla.',
        'Foto de perfil (opcional): la imagen que decidas tomar o elegir de tu galería. Se reduce a 400 × 400 píxeles antes de guardarse.',
        'Datos de tus reportes: categoría, título, dirección (calle, número, colonia, código postal y municipio), la descripción que escribas y la fecha y hora en que se crea.',
        'Ubicación del problema: las coordenadas (latitud y longitud) del punto que marcas en el mapa al crear un reporte.',
        'Ubicación de tu teléfono: solo si tocas el botón "Mi ubicación", se consulta una vez el GPS para colocar el punto en el mapa. No se guarda tu ubicación, solo el punto del reporte.',
        'Datos técnicos para notificaciones: un identificador del teléfono (token de Firebase Cloud Messaging) que permite enviarte avisos sobre tus reportes, y tu preferencia de recibirlos o no.',
        'Datos de uso del servicio: el número de reportes que has enviado y el estado de cada uno.',
      ],
      'URBO no solicita tu teléfono, domicilio particular, fecha de nacimiento, CURP, datos bancarios ni datos de tus redes sociales.',
    ],
  ),
  (
    titulo: 'Datos personales sensibles',
    bloques: [
      'URBO no solicita datos personales sensibles (por ejemplo, de salud, origen étnico, creencias religiosas, '
          'opiniones políticas o vida sexual).',
      'Te pedimos no escribir en el título ni en la descripción de tus reportes información sensible tuya o de otras '
          'personas, ni datos que permitan identificar a terceros (nombres, placas de vehículos, teléfonos). Los '
          'reportes son visibles para los vecinos registrados y el comité podrá eliminar los que la contengan.',
    ],
  ),
  (
    titulo: 'Finalidades primarias (necesarias para el servicio)',
    bloques: [
      'Usamos tus datos para:',
      [
        'Crear y administrar tu cuenta, identificarte al iniciar sesión y permitirte recuperar tu contraseña.',
        'Registrar tus reportes, mostrarlos en la lista de la colonia y permitir que el comité vecinal los atienda.',
        'Ubicar con precisión cada problema en el mapa para que el comité pueda llegar al lugar.',
        'Detectar reportes repetidos sobre el mismo problema (por categoría, cercanía en el mapa y parecido del texto).',
        'Enviarte notificaciones cuando tu reporte se recibe, cambia de estado, se resuelve o se elimina.',
        'Mostrar tu foto o tus iniciales en tu perfil y, al comité, en la lista de usuarios.',
        'Mantener la seguridad de la plataforma y evitar usos indebidos.',
      ],
      'Sin estos usos no es posible prestarte el servicio.',
    ],
  ),
  (
    titulo: 'Finalidades secundarias',
    bloques: [
      'De forma adicional, usamos la información de los reportes para generar estadísticas y resúmenes mensuales '
          '(por categoría, estado, semana y colonia) que ayudan al comité a planear su trabajo. Estas estadísticas se '
          'presentan de forma agregada y no muestran tu correo ni tu foto.',
      'Si no deseas que tus reportes se usen con esta finalidad, puedes indicarlo escribiendo a $_correoContacto. '
          'Tu negativa no será motivo para negarte el servicio.',
    ],
  ),
  (
    titulo: '¿Quién puede ver tu información?',
    bloques: [
      [
        'Los vecinos registrados en URBO pueden ver los reportes de la colonia: título, categoría, dirección, descripción, punto en el mapa, estado, fecha y el nombre corto de quien reportó (primer nombre y primer apellido).',
        'Tu correo electrónico, tu foto de perfil y tu número de reportes solo los puede ver el comité vecinal (cuentas con rol Administrador) además de ti.',
        'Ningún otro vecino puede ver tu correo, tu foto ni tus notificaciones.',
      ],
    ],
  ),
  (
    titulo: 'Transferencias y proveedores',
    bloques: [
      'No vendemos, rentamos ni compartimos tus datos con terceros con fines comerciales o publicitarios. Para operar '
          'la app nos apoyamos en los siguientes proveedores, que tratan los datos únicamente por cuenta nuestra:',
      [
        'Google Firebase (Google LLC): autenticación, base de datos, almacenamiento de fotos de perfil y notificaciones. Los datos pueden alojarse en servidores ubicados en Estados Unidos.',
        'OpenStreetMap y su servicio de búsqueda Nominatim (OpenStreetMap Foundation): muestran el mapa y convierten direcciones en puntos del mapa y viceversa. Para ello reciben la dirección que escribes o el punto que marcas, pero no tu nombre ni tu correo.',
      ],
      'Tus datos solo se entregarán a una autoridad cuando exista un requerimiento fundado y motivado conforme a la ley.',
    ],
  ),
  (
    titulo: 'Uso de la ubicación',
    bloques: [
      [
        'URBO no rastrea tu ubicación ni la consulta en segundo plano.',
        'El GPS se usa una sola vez y solo cuando tocas "Mi ubicación" al crear un reporte.',
        'Lo que se guarda es el punto del problema que tú confirmas, no el lugar donde estás.',
        'Puedes crear reportes sin dar permiso de ubicación: basta con tocar el mapa o buscar la dirección.',
        'Puedes retirar el permiso en cualquier momento desde los ajustes de tu teléfono.',
      ],
    ],
  ),
  (
    titulo: 'Uso de la cámara y de tus fotos',
    bloques: [
      'La app solo accede a la cámara o a tu galería cuando decides poner o cambiar tu foto de perfil, y únicamente '
          'a la imagen que eliges. No se leen otras fotos ni sus datos de ubicación. Puedes quitar tu foto en cualquier '
          'momento desde "Mi perfil".',
    ],
  ),
  (
    titulo: 'Notificaciones',
    bloques: [
      'Puedes activar o desactivar las notificaciones en "Mi perfil" → "Notificaciones" o desde los ajustes de tu '
          'teléfono. Al desactivarlas o cerrar sesión, el identificador de tu teléfono se elimina de tu cuenta. Las '
          'notificaciones dentro de la app seguirán disponibles en la sección "Notificaciones".',
    ],
  ),
  (
    titulo: 'Conservación de los datos',
    bloques: [
      [
        'Tus datos de cuenta se conservan mientras tu cuenta esté activa.',
        'Tus reportes se conservan mientras sean útiles para el seguimiento del comité. Los reportes resueltos pueden archivarse y seguir disponibles para estadísticas.',
        'Si eliminas un reporte, se borra de la base de datos y deja de verse; la notificación de que fue enviado puede permanecer en tu historial.',
        'Si solicitas la cancelación de tu cuenta, eliminaremos tus datos personales y tu foto; los reportes podrán conservarse sin datos que te identifiquen para fines estadísticos.',
      ],
    ],
  ),
  (
    titulo: 'Medidas de seguridad',
    bloques: [
      'Aplicamos medidas administrativas, técnicas y físicas para proteger tus datos, entre ellas:',
      [
        'Comunicación cifrada (HTTPS/TLS) entre la app y los servidores.',
        'Contraseñas cifradas que nadie puede consultar.',
        'Reglas de seguridad en la base de datos: cada vecino solo puede modificar su propia información y solo el comité puede cambiar el estado de los reportes.',
        'Acceso al panel web limitado a cuentas con rol Administrador.',
      ],
      'Ningún sistema es infalible. Si detectamos una vulneración de seguridad que afecte tus datos, te lo informaremos '
          'por correo o dentro de la app para que puedas tomar medidas.',
    ],
  ),
  (
    titulo: 'Tus derechos ARCO',
    bloques: [
      'Tienes derecho a:',
      [
        'Acceso: conocer qué datos tenemos de ti y cómo los usamos.',
        'Rectificación: corregirlos si son inexactos o están incompletos.',
        'Cancelación: pedir que los eliminemos cuando consideres que no se usan conforme a este aviso.',
        'Oposición: oponerte a su uso para fines específicos.',
      ],
      'Algunos los puedes ejercer directamente en la app: editar tu nombre y apellidos, cambiar o quitar tu foto, '
          'desactivar notificaciones y eliminar tus reportes. Para todo lo demás envía una solicitud a $_correoContacto '
          'con: tu nombre completo, el correo de tu cuenta, el derecho que deseas ejercer, una descripción clara de lo '
          'que solicitas y, en su caso, documentos que acrediten tu identidad o la de tu representante.',
      'Te responderemos al correo desde el que escribas, en los plazos que establece la legislación vigente, '
          'indicando si la solicitud procede y, en su caso, la haremos efectiva.',
    ],
  ),
  (
    titulo: 'Revocación del consentimiento y límites de uso',
    bloques: [
      'Puedes revocar en cualquier momento tu consentimiento para el uso de tus datos, o pedirnos que limitemos su uso '
          'o divulgación, siguiendo el mismo procedimiento de los derechos ARCO. Ten en cuenta que, si revocas el '
          'consentimiento para las finalidades primarias, no podremos seguir prestándote el servicio y tu cuenta será '
          'dada de baja.',
    ],
  ),
  (
    titulo: 'Menores de edad',
    bloques: [
      'URBO está dirigida a personas mayores de 18 años. Si eres menor de edad, usa la app con el permiso y la '
          'supervisión de tu madre, padre o tutor. Si nos enteramos de que una cuenta pertenece a un menor sin '
          'autorización, podremos darla de baja.',
    ],
  ),
  (
    titulo: 'Tecnologías de almacenamiento',
    bloques: [
      'La app y el panel web guardan en tu dispositivo la información necesaria para mantener tu sesión iniciada y '
          'funcionar sin conexión (por ejemplo, una copia temporal de los reportes). No usamos cookies de publicidad '
          'ni herramientas de rastreo de terceros.',
    ],
  ),
  (
    titulo: 'Cambios a este aviso',
    bloques: [
      'Este aviso puede cambiar por nuevas funciones de la app, requisitos legales o cambios en nuestros proveedores. '
          'Publicaremos cualquier cambio en esta misma sección con su fecha de actualización y, si el cambio es '
          'importante, te avisaremos dentro de la app.',
    ],
  ),
  (
    titulo: 'Autoridad y consentimiento',
    bloques: [
      'Si consideras que tu derecho a la protección de datos personales ha sido vulnerado, puedes acudir ante la '
          'autoridad competente en la materia.',
      'Al crear tu cuenta y marcar la casilla "Acepto el aviso de privacidad", manifiestas que leíste este aviso y '
          'que consientes el uso de tus datos en los términos aquí descritos.',
    ],
  ),
];

/// Recuadro inicial con lo más importante del aviso.
class _Resumen extends StatelessWidget {
  const _Resumen();

  @override
  Widget build(BuildContext context) {
    const puntos = [
      'Solo pedimos lo necesario: nombre, correo y los datos de tus reportes.',
      'Tu ubicación se usa solo cuando tú tocas "Mi ubicación"; no te rastreamos.',
      'Los vecinos ven tus reportes, pero no tu correo ni tu foto.',
      'No vendemos ni compartimos tus datos con fines comerciales.',
      'Puedes corregir, eliminar o pedir la baja de tus datos en cualquier momento.',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: UrboColores.grisAviso, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('En resumen', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final p in puntos) _Vineta(texto: p, icono: Icons.check_rounded),
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.numero, required this.seccion});

  final int numero;
  final _SeccionAviso seccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$numero. ${seccion.titulo}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final bloque in seccion.bloques)
            if (bloque is List<String>)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(children: [for (final v in bloque) _Vineta(texto: v)]),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(bloque as String, style: _estiloTexto),
              ),
        ],
      ),
    );
  }
}

const _estiloTexto = TextStyle(fontSize: 14, height: 1.5, color: UrboColores.textoSecundario);

class _Vineta extends StatelessWidget {
  const _Vineta({required this.texto, this.icono});

  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3, right: 8),
            child: icono == null
                ? const Padding(
                    padding: EdgeInsets.only(top: 5, left: 4, right: 2),
                    child: CircleAvatar(radius: 2.5, backgroundColor: UrboColores.textoSecundario),
                  )
                : Icon(icono, size: 16, color: UrboColores.resueltoTexto),
          ),
          Expanded(child: Text(texto, style: _estiloTexto)),
        ],
      ),
    );
  }
}
