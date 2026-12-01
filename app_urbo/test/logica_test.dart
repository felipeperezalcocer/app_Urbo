import 'dart:math';

import 'package:app_urbo/core/modelos/reporte.dart';
import 'package:app_urbo/core/servicios/duplicados.dart';
import 'package:app_urbo/core/servicios/pdf_resumen.dart';
import 'package:app_urbo/core/servicios/resumen_mensual.dart';
import 'package:app_urbo/core/utilidades/formato_fecha.dart';
import 'package:app_urbo/core/utilidades/geo.dart';
import 'package:app_urbo/core/utilidades/texto.dart';
import 'package:app_urbo/core/utilidades/validadores.dart';
import 'package:flutter_test/flutter_test.dart';

/// Crea un reporte de prueba con valores por defecto.
Reporte _reporte({
  String id = 'r',
  String titulo = 'Bache',
  CategoriaReporte categoria = CategoriaReporte.baches,
  String? personalizada,
  String colonia = 'Col. Centro',
  EstadoReporte estado = EstadoReporte.pendiente,
  String autorId = 'yo',
  required DateTime fecha,
  DateTime? resuelto,
}) => Reporte(
  id: id,
  titulo: titulo,
  categoria: categoria,
  categoriaPersonalizada: personalizada,
  direccion: 'Calle Juárez, $colonia',
  colonia: colonia,
  estado: estado,
  autorId: autorId,
  autorNombre: 'Felipe Pérez',
  fechaCreacion: fecha,
  fechaResuelto: resuelto,
);

void main() {
  group('Texto.extraerColonia', () {
    test('detecta "Col." y corta en el punto', () {
      expect(Texto.extraerColonia('Calle Hidalgo s/n, Col. Centro. Frente a la escuela'), 'Col. Centro');
    });
    test('detecta poblados y unifica mayúsculas', () {
      expect(Texto.extraerColonia('pob. gregorio méndez, calle 5'), 'Pob. Gregorio Méndez');
    });
    test('convierte "colonia" en "Col."', () {
      expect(Texto.extraerColonia('Av. Principal #45 colonia la esperanza'), 'Col. La Esperanza');
    });
    test('devuelve vacío si no hay colonia', () {
      expect(Texto.extraerColonia('Frente a la tienda La Esperanza'), '');
    });
  });

  group('Dirección', () {
    test('se une en una línea legible', () {
      expect(
        Reporte.unirDireccion(
          calle: 'Calle Hidalgo',
          numero: '12',
          colonia: 'Col. Centro',
          codigoPostal: '86690',
          municipio: 'Cunduacán',
        ),
        'Calle Hidalgo #12, Col. Centro, C.P. 86690, Cunduacán',
      );
      expect(
        Reporte.unirDireccion(
          calle: 'Calle 5',
          numero: '',
          colonia: 'Pob. Gregorio Méndez',
          codigoPostal: '',
          municipio: 'Cunduacán',
        ),
        'Calle 5 s/n, Pob. Gregorio Méndez, Cunduacán',
      );
    });
    test('la colonia se unifica para las estadísticas', () {
      expect(Texto.normalizarColonia('centro'), 'Col. Centro');
      expect(Texto.normalizarColonia('colonia  las flores'), 'Col. Las Flores');
      expect(Texto.normalizarColonia('Pob. gregorio méndez'), 'Pob. Gregorio Méndez');
      expect(Texto.normalizarColonia('  '), '');
    });
    test('distancia entre dos puntos', () {
      const a = (latitud: 18.0656, longitud: -93.1736);
      const b = (latitud: 18.0665, longitud: -93.1736); // ~100 m al norte
      expect(Geo.distanciaMetros(a, b), closeTo(100, 2));
    });
  });

  test('Texto.normalizar ignora acentos y mayúsculas', () {
    expect(Texto.normalizar('JUÁREZ Méndez'), 'juarez mendez');
  });

  group('FormatoFecha', () {
    final fecha = DateTime(2026, 10, 26, 14, 32);
    test('fecha y hora como en los bocetos', () {
      expect(FormatoFecha.fechaHora(fecha), '26/10/2026 · 2:32 p. m.');
      expect(FormatoFecha.hora(DateTime(2026, 1, 1, 0, 5)), '12:05 a. m.');
      expect(FormatoFecha.mesAnio(fecha), 'Octubre 2026');
    });
    test('tiempo relativo', () {
      final ahora = DateTime(2026, 10, 26, 16, 0);
      expect(FormatoFecha.relativa(DateTime(2026, 10, 26, 15, 59), ahora: ahora), 'Hace 1 min');
      expect(FormatoFecha.relativa(DateTime(2026, 10, 26, 14, 0), ahora: ahora), 'Hace 2 h');
      expect(FormatoFecha.relativa(DateTime(2026, 10, 25, 9, 0), ahora: ahora), 'Ayer');
      expect(FormatoFecha.relativa(DateTime(2026, 10, 21, 9, 0), ahora: ahora), '21/10');
    });
  });

  group('Validadores', () {
    test('correo', () {
      expect(Validadores.correo('felipe@correo.com'), isNull);
      expect(Validadores.correo('felipe@correo'), isNotNull);
      expect(Validadores.correo(''), isNotNull);
    });
    test('contraseña y confirmación', () {
      expect(Validadores.contrasena('1234567'), isNotNull);
      expect(Validadores.contrasena('12345678'), isNull);
      expect(Validadores.confirmarContrasena('abc', 'abd'), isNotNull);
      expect(Validadores.confirmarContrasena('abc', 'abc'), isNull);
    });
    // Error 19 (pruebas de sistema): el mensaje decía «La contraseña es obligatorio».
    test('los mensajes de campo vacío concuerdan en género y número', () {
      expect(Validadores.requerido('', campo: 'La contraseña'), 'La contraseña es obligatoria');
      expect(Validadores.requerido(' ', campo: 'La contraseña actual'), 'La contraseña actual es obligatoria');
      expect(Validadores.nombre('', campo: 'Los apellidos'), 'Los apellidos son obligatorios');
      expect(Validadores.nombre('L', campo: 'Los apellidos'), 'Los apellidos son muy cortos');
      expect(Validadores.nombre(''), 'El nombre es obligatorio');
      expect(Validadores.requerido(''), 'Este campo es obligatorio');
    });
  });

  group('ResumenMensual', () {
    final mes = DateTime(2026, 10);
    final reportes = [
      _reporte(id: '1', fecha: DateTime(2026, 10, 2), estado: EstadoReporte.resuelto, resuelto: DateTime(2026, 10, 4)),
      _reporte(
        id: '2',
        fecha: DateTime(2026, 10, 9),
        categoria: CategoriaReporte.agua,
        estado: EstadoReporte.enProceso,
      ),
      _reporte(
        id: '3',
        fecha: DateTime(2026, 10, 30),
        categoria: CategoriaReporte.otra,
        personalizada: 'Drenaje tapado',
        colonia: 'Col. Las Flores',
        autorId: 'otro',
      ),
    ];
    final r = ResumenMensual.calcular(mes, reportes, totalMesAnterior: 2);

    test('totales por estado y categoría', () {
      expect(r.total, 3);
      expect(r.porEstado[EstadoReporte.resuelto], 1);
      expect(r.porCategoria[CategoriaReporte.otra], 1);
      expect(r.otrasCategorias.single.key, 'Drenaje tapado');
      expect(r.tasaResolucion, 33);
    });
    test('semanas, colonias, promedio y variación', () {
      expect(r.porSemana, [1, 1, 0, 0, 1]);
      expect(r.etiquetasSemanas.last, '29–31');
      expect(r.colonias.first.key, 'Col. Centro');
      expect(r.promedioDiasResolucion, closeTo(2, 0.01));
      expect(r.variacionPorcentaje, 50);
    });
    test('delMes toma solo los reportes del mes y cuenta el anterior', () {
      final todos = [
        ...reportes,
        _reporte(id: 'sep1', fecha: DateTime(2026, 9, 30, 23, 59)),
        _reporte(id: 'sep2', fecha: DateTime(2026, 9, 1)),
        _reporte(id: 'nov', fecha: DateTime(2026, 11, 1)),
      ];
      final octubre = ResumenMensual.delMes(DateTime(2026, 10, 15), todos);
      expect(octubre.total, 3);
      expect(octubre.totalMesAnterior, 2);
      expect(octubre.reportes.first.id, '3'); // del más reciente al más antiguo
    });
  });

  group('Duplicados', () {
    // Caso del boceto W3.
    final original = _reporte(
      id: 'orig',
      titulo: 'Bache frente a la escuela',
      fecha: DateTime(2026, 10, 26, 9),
    ).copiaConDireccion('Calle Hidalgo, frente a la escuela');
    final repetido = _reporte(
      id: 'dup',
      titulo: 'Bache en Hidalgo, escuela',
      fecha: DateTime(2026, 10, 26, 13, 15),
    ).copiaConDireccion('Calle Hidalgo, frente a la primaria');
    final otroLugar = _reporte(
      id: 'otro',
      titulo: 'Bache en calle Juárez',
      fecha: DateTime(2026, 10, 27),
    ).copiaConDireccion('Calle Juárez #120, Col. Centro');

    test('detecta el reporte repetido y apunta al original', () {
      final d = detectarDuplicados([original, repetido, otroLugar]);
      expect(d.keys, ['dup']);
      expect(d['dup']!.original.id, 'orig');
    });
    test('dos baches en calles distintas de la misma colonia no son duplicados', () {
      final juarez = _reporte(
        id: 'j',
        titulo: 'Bache en calle Juárez',
        fecha: DateTime(2026, 10, 20),
      ).copiaConDireccion('Calle Juárez, Col. Centro');
      final hidalgo = _reporte(
        id: 'h',
        titulo: 'Bache en calle Hidalgo',
        fecha: DateTime(2026, 10, 21),
      ).copiaConDireccion('Calle Hidalgo, Col. Centro');
      expect(detectarDuplicados([juarez, hidalgo]), isEmpty);
    });
    test('con ubicación: a pocos metros es duplicado aunque el texto sea distinto', () {
      final a = _reporte(
        id: 'a',
        titulo: 'Hoyo enorme',
        fecha: DateTime(2026, 10, 20),
      ).copiaCon(ubicacion: (latitud: 18.06560, longitud: -93.17360));
      final b = _reporte(id: 'b', titulo: 'Bache peligroso', fecha: DateTime(2026, 10, 21)).copiaCon(
        ubicacion: (latitud: 18.06580, longitud: -93.17360), // ~22 m
      );
      final d = detectarDuplicados([a, b]);
      expect(d['b']!.original.id, 'a');
      expect(d['b']!.distanciaMetros, closeTo(22, 2));
    });
    test('con ubicación: lejos no es duplicado aunque el texto sea igual', () {
      final a = original.copiaCon(ubicacion: (latitud: 18.0656, longitud: -93.1736));
      final b = repetido.copiaCon(ubicacion: (latitud: 18.0700, longitud: -93.1736)); // ~490 m
      expect(detectarDuplicados([a, b]), isEmpty);
    });
    test('no marca reportes de otra categoría, resueltos o descartados', () {
      expect(detectarDuplicados([original, repetido.copiaCon(categoria: CategoriaReporte.agua)]), isEmpty);
      expect(detectarDuplicados([original, repetido.copiaCon(estado: EstadoReporte.resuelto)]), isEmpty);
      expect(detectarDuplicados([original, repetido.copiaCon(noDuplicado: true)]), isEmpty);
    });

    // Error 21 (pruebas de carga): con miles de reportes el panel se congelaba.
    test('con 3000 reportes, el índice por zonas da lo mismo que comparar todos y es rápido', () {
      final azar = Random(21);
      final categorias = CategoriaReporte.values;
      final lista = List.generate(3000, (i) {
        final c = categorias[azar.nextInt(4)];
        return Reporte(
          id: 'r$i',
          titulo: ['Bache profundo', 'Luminaria fundida', 'Sin agua desde ayer', 'Drenaje tapado'][azar.nextInt(4)],
          categoria: c,
          categoriaPersonalizada: c == CategoriaReporte.otra ? ['Limpieza', 'Drenaje'][azar.nextInt(2)] : null,
          direccion: 'Calle Hidalgo, Col. Centro',
          calle: ['Calle Hidalgo', 'Calle Juárez', 'Calle Morelos', 'Calle 2 de Abril'][azar.nextInt(4)],
          numero: '${azar.nextInt(300)}',
          colonia: 'Col. Centro',
          estado: EstadoReporte.values[azar.nextInt(3)],
          autorId: 'a',
          autorNombre: 'Vecino',
          fechaCreacion: DateTime(2026, 10, 1).add(Duration(minutes: i * 20)),
          // 1 de cada 10 es un reporte antiguo sin punto en el mapa.
          ubicacion: azar.nextInt(10) == 0
              ? null
              : (latitud: 18.06585 + (azar.nextDouble() - .5) * .02, longitud: -93.17303 + (azar.nextDouble() - .5) * .02),
          archivado: azar.nextInt(20) == 0,
          noDuplicado: azar.nextInt(20) == 0,
        );
      });
      final reloj = Stopwatch()..start();
      final rapido = detectarDuplicados(lista);
      final msRapido = reloj.elapsedMilliseconds;
      final completo = detectarDuplicados(lista, porZonas: false);
      expect(rapido.keys.toSet(), completo.keys.toSet());
      for (final id in rapido.keys) {
        expect(rapido[id]!.original.id, completo[id]!.original.id, reason: id);
        expect(rapido[id]!.similitud, completo[id]!.similitud);
      }
      expect(rapido, isNotEmpty);
      expect(msRapido, lessThan(500));
    });
  });

  test('el PDF se genera aunque los textos tengan emojis y comillas tipográficas', () async {
    final resumen = ResumenMensual.calcular(DateTime(2026, 10), [
      _reporte(titulo: 'Bache “enorme” – urgente 🚧', fecha: DateTime(2026, 10, 3)),
    ]);
    final bytes = await generarPdfResumen(resumen);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}

/// Ayudas para crear variantes de un reporte en las pruebas.
extension on Reporte {
  Reporte copiaConDireccion(String direccion) => _copia(this, direccion: direccion);
  Reporte copiaCon({CategoriaReporte? categoria, EstadoReporte? estado, bool? noDuplicado, Coordenadas? ubicacion}) =>
      _copia(this, categoria: categoria, estado: estado, noDuplicado: noDuplicado, ubicacion: ubicacion);
}

Reporte _copia(
  Reporte r, {
  String? direccion,
  CategoriaReporte? categoria,
  EstadoReporte? estado,
  bool? noDuplicado,
  Coordenadas? ubicacion,
}) => Reporte(
  id: r.id,
  titulo: r.titulo,
  categoria: categoria ?? r.categoria,
  direccion: direccion ?? r.direccion,
  colonia: r.colonia,
  estado: estado ?? r.estado,
  autorId: r.autorId,
  autorNombre: r.autorNombre,
  fechaCreacion: r.fechaCreacion,
  noDuplicado: noDuplicado ?? r.noDuplicado,
  ubicacion: ubicacion ?? r.ubicacion,
);
