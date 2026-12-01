import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../modelos/reporte.dart';
import '../utilidades/formato_fecha.dart';
import 'resumen_mensual.dart';

/// Genera el PDF del resumen mensual y devuelve sus bytes.
///
/// No usa `dart:io`, así que también funciona en el panel web.
/// [logo] es el PNG del logo (blanco con fondo transparente); es opcional.
Future<Uint8List> generarPdfResumen(ResumenMensual resumen, {Uint8List? logo}) {
  final documento = pw.Document(
    title: 'URBO - Resumen mensual ${FormatoFecha.mesAnio(resumen.mes)}',
    author: 'URBO · ComunIT',
  );
  final generado = DateTime.now();

  documento.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(36),
      // Fuentes estándar del PDF: no se incrustan, así el archivo y la app pesan menos.
      theme: pw.ThemeData.withFont(base: pw.Font.helvetica(), bold: pw.Font.helveticaBold()),
      footer: (contexto) => _pie(resumen, contexto),
      build: (contexto) => [
        _encabezado(resumen, generado, logo),
        pw.SizedBox(height: 18),
        _indicadores(resumen),
        pw.SizedBox(height: 22),
        if (resumen.total == 0)
          _parrafo('No hubo reportes registrados en este mes.')
        else ...[
          _seccion('Reportes por estado'),
          _barraEstados(resumen),
          pw.SizedBox(height: 18),
          _seccion('Reportes por categoría'),
          ..._barras({
            for (final c in CategoriaReporte.values)
              c == CategoriaReporte.otra ? 'Otras' : c.nombre: resumen.porCategoria[c]!,
          }),
          if (resumen.otrasCategorias.isNotEmpty)
            _parrafo('"Otras" incluye: ${resumen.otrasCategorias.map((e) => '${e.key} (${e.value})').join(', ')}.'),
          pw.SizedBox(height: 18),
          _seccion('Reportes por semana del mes'),
          ..._barras({
            for (var i = 0; i < resumen.porSemana.length; i++)
              'Días ${resumen.etiquetasSemanas[i]}': resumen.porSemana[i],
          }),
          if (resumen.colonias.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _seccion('Colonias con más reportes'),
            ..._barras({for (final c in resumen.colonias) c.key: c.value}),
          ],
          pw.SizedBox(height: 22),
          _seccion('Detalle de reportes (${resumen.total})'),
          _tablaReportes(resumen.reportes),
        ],
      ],
    ),
  );

  return documento.save();
}

// ---------------------------------------------------------------------------
// Colores y estilos (los mismos de la app).
// ---------------------------------------------------------------------------

const _negro = PdfColor.fromInt(0xFF1C1C1C);
const _gris = PdfColor.fromInt(0xFF6B6B6B);
const _grisTenue = PdfColor.fromInt(0xFF9A9A9A);
const _borde = PdfColor.fromInt(0xFFE4E4E4);
const _pista = PdfColor.fromInt(0xFFEFEFEF);
const _fondoSuave = PdfColor.fromInt(0xFFF5F5F5);

PdfColor _colorEstado(EstadoReporte e) => switch (e) {
  EstadoReporte.pendiente => const PdfColor.fromInt(0xFFFFD43B),
  EstadoReporte.enProceso => const PdfColor.fromInt(0xFFFF9F1C),
  EstadoReporte.resuelto => const PdfColor.fromInt(0xFF2DBE60),
};

/// Las fuentes estándar del PDF solo soportan caracteres latinos (Latin-1).
/// Se reemplazan comillas tipográficas, guiones largos, etc., y se quitan
/// emojis para que el PDF nunca falle por un texto escrito por un vecino.
String _t(String texto) {
  const reemplazos = {'“': '"', '”': '"', '‘': "'", '’': "'", '–': '-', '—': '-', '…': '...', '•': '·', ' ': ' '};
  final buffer = StringBuffer();
  for (final rune in texto.runes) {
    final caracter = String.fromCharCode(rune);
    final reemplazo = reemplazos[caracter];
    if (reemplazo != null) {
      buffer.write(reemplazo);
    } else if (rune <= 0xFF) {
      buffer.write(caracter);
    }
  }
  return buffer.toString();
}

// ---------------------------------------------------------------------------
// Bloques del documento.
// ---------------------------------------------------------------------------

pw.Widget _encabezado(ResumenMensual r, DateTime generado, Uint8List? logo) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(18),
    decoration: pw.BoxDecoration(color: _negro, borderRadius: pw.BorderRadius.circular(12)),
    child: pw.Row(
      children: [
        if (logo != null) ...[pw.Image(pw.MemoryImage(logo), width: 40, height: 40), pw.SizedBox(width: 14)],
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'URBO',
                style: pw.TextStyle(color: PdfColors.white, fontSize: 22, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Resumen mensual de reportes',
                style: const pw.TextStyle(color: PdfColor.fromInt(0xFFCFCFCF), fontSize: 11),
              ),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              _t(FormatoFecha.mesAnio(r.mes)),
              style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              _t('Generado: ${FormatoFecha.fechaHora(generado)}'),
              style: const pw.TextStyle(color: _grisTenue, fontSize: 9),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _indicadores(ResumenMensual r) {
  final variacion = r.variacionPorcentaje;
  final textoVariacion = variacion == null
      ? 'Mes anterior: ${r.totalMesAnterior ?? '-'}'
      : '${variacion >= 0 ? '+' : ''}$variacion% vs mes anterior';
  final promedio = r.promedioDiasResolucion;

  return pw.Row(
    children: [
      _indicador('Reportes del mes', '${r.total}', textoVariacion),
      pw.SizedBox(width: 10),
      _indicador('Resueltos', '${r.resueltos}', '${r.tasaResolucion}% del mes'),
      pw.SizedBox(width: 10),
      _indicador(
        'En curso',
        '${r.porEstado[EstadoReporte.pendiente]! + r.porEstado[EstadoReporte.enProceso]!}',
        '${r.porEstado[EstadoReporte.pendiente]} pend. · ${r.porEstado[EstadoReporte.enProceso]} en proceso',
      ),
      pw.SizedBox(width: 10),
      _indicador('Tiempo de solución', promedio == null ? '-' : '${promedio.toStringAsFixed(1)} d', 'promedio en días'),
    ],
  );
}

pw.Widget _indicador(String etiqueta, String valor, String detalle) {
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borde),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(_t(etiqueta), style: const pw.TextStyle(color: _gris, fontSize: 9)),
          pw.SizedBox(height: 4),
          pw.Text(
            _t(valor),
            style: pw.TextStyle(color: _negro, fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 2),
          pw.Text(_t(detalle), style: const pw.TextStyle(color: _grisTenue, fontSize: 8)),
        ],
      ),
    ),
  );
}

pw.Widget _seccion(String titulo) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 8),
  child: pw.Text(
    _t(titulo),
    style: pw.TextStyle(color: _negro, fontSize: 13, fontWeight: pw.FontWeight.bold),
  ),
);

pw.Widget _parrafo(String texto) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 4),
  child: pw.Text(_t(texto), style: const pw.TextStyle(color: _gris, fontSize: 9)),
);

/// Barra apilada con la proporción de cada estado + leyenda con cifras.
pw.Widget _barraEstados(ResumenMensual r) {
  return pw.Column(
    children: [
      pw.ClipRRect(
        horizontalRadius: 5,
        verticalRadius: 5,
        child: pw.Row(
          children: [
            for (final e in EstadoReporte.values)
              if (r.porEstado[e]! > 0)
                pw.Expanded(
                  flex: r.porEstado[e]!,
                  child: pw.Container(height: 14, color: _colorEstado(e)),
                ),
          ],
        ),
      ),
      pw.SizedBox(height: 8),
      for (final e in EstadoReporte.values)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            children: [
              pw.Container(
                width: 9,
                height: 9,
                decoration: pw.BoxDecoration(color: _colorEstado(e), shape: pw.BoxShape.circle),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(child: pw.Text(_t(e.nombre), style: const pw.TextStyle(fontSize: 10))),
              pw.Text(
                '${r.porEstado[e]}  ·  ${(r.porEstado[e]! * 100 / r.total).round()}%',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Filas con etiqueta, barra horizontal proporcional y valor.
List<pw.Widget> _barras(Map<String, int> valores) {
  const anchoMaximo = 300.0;
  final maximo = valores.values.fold(0, (a, b) => a > b ? a : b);
  return [
    for (final entrada in valores.entries)
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          children: [
            pw.SizedBox(
              width: 130,
              child: pw.Text(_t(entrada.key), style: const pw.TextStyle(fontSize: 10), maxLines: 1),
            ),
            pw.Stack(
              children: [
                pw.Container(
                  width: anchoMaximo,
                  height: 10,
                  decoration: pw.BoxDecoration(color: _pista, borderRadius: pw.BorderRadius.circular(5)),
                ),
                if (entrada.value > 0)
                  pw.Container(
                    width: (anchoMaximo * entrada.value / maximo).clamp(10, anchoMaximo),
                    height: 10,
                    decoration: pw.BoxDecoration(color: _negro, borderRadius: pw.BorderRadius.circular(5)),
                  ),
              ],
            ),
            pw.SizedBox(width: 10),
            pw.Text('${entrada.value}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
  ];
}

pw.Widget _tablaReportes(List<Reporte> reportes) {
  return pw.TableHelper.fromTextArray(
    headers: const ['Fecha', 'Título', 'Categoría', 'Colonia', 'Estado'],
    data: [
      for (final r in reportes)
        [
          FormatoFecha.fecha(r.fechaCreacion),
          _t(r.titulo),
          _t(r.nombreCategoria),
          _t(r.colonia.isEmpty ? '-' : r.colonia),
          r.estado.nombre,
        ],
    ],
    headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _gris),
    headerDecoration: const pw.BoxDecoration(color: _fondoSuave),
    cellStyle: const pw.TextStyle(fontSize: 9, color: _negro),
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    headerAlignment: pw.Alignment.centerLeft,
    border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _borde, width: 0.5)),
    columnWidths: const {
      0: pw.FixedColumnWidth(62),
      1: pw.FlexColumnWidth(3),
      2: pw.FlexColumnWidth(2),
      3: pw.FlexColumnWidth(2),
      4: pw.FixedColumnWidth(62),
    },
  );
}

pw.Widget _pie(ResumenMensual r, pw.Context contexto) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 12),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          _t('URBO · ComunIT - Resumen ${FormatoFecha.mesAnio(r.mes)}'),
          style: const pw.TextStyle(color: _grisTenue, fontSize: 8),
        ),
        pw.Text(
          'Página ${contexto.pageNumber} de ${contexto.pagesCount}',
          style: const pw.TextStyle(color: _grisTenue, fontSize: 8),
        ),
      ],
    ),
  );
}
