import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'pedido.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'theme/app_colors.dart';

class PdfHelper {
  // ── FUNCIÓN 1: CREA EL DISEÑO DEL PDF (PARA NO REPETIR CÓDIGO) ──
  static Future<pw.Document> _crearDocumentoPdf(Pedido pedido) async {
    final pdf = pw.Document();
    final fMon = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final fFecha = DateFormat("dd/MM/yyyy  HH:mm 'hrs'");
    final fEmision = DateFormat("dd/MM/yyyy");
    final granTotal = pedido.total;
    final numNota = pedido.fechaRegistro.millisecondsSinceEpoch
        .remainder(100000)
        .toString()
        .padLeft(5, '0');

    pw.MemoryImage? logo;
    try {
      final ByteData data = await rootBundle.load('assets/logo.png');
      logo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {}

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            // ENCABEZADO
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 100,
                  height: 100,
                  child: logo != null
                      ? pw.Image(logo, fit: pw.BoxFit.contain)
                      : pw.SizedBox(),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Nota de Remisión',
                        style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          color: AppPdfColors.textoPrimario,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        "Shely's Pastelería",
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: AppPdfColors.textoSecundario,
                          fontStyle: pw.FontStyle.italic,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        children: [
                          _iconoCuadro(AppPdfColors.seleccionado),
                          pw.SizedBox(width: 4),
                          pw.Text(
                            'saboreartepasteleria@gmail.com',
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.SizedBox(width: 14),
                          _iconoCuadro(AppPdfColors.seleccionado),
                          pw.SizedBox(width: 4),
                          pw.Text(
                            '2261009863',
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: AppPdfColors.vino, width: 1.5),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(6),
                    ),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'N.°',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: AppPdfColors.textoPrimario,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        numNota,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: AppPdfColors.textoPrimario,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 12),
            pw.Divider(color: AppPdfColors.oro, thickness: 1.5),
            pw.SizedBox(height: 10),

            // DATOS DEL CLIENTE
            _campoFila('Cliente', pedido.cliente),
            pw.SizedBox(height: 5),
            _campoFila('Teléfono', pedido.telefono),
            pw.SizedBox(height: 5),
            _campoFila(
              'Dirección',
              pedido.entregaDomicilio
                  ? (pedido.direccion ?? 'A domicilio')
                  : 'Recoge en local',
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                pw.Expanded(
                  child: _campoDuplo(
                    'Fecha de emisión\ndel pedido',
                    fEmision.format(pedido.fechaRegistro),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _campoDuplo(
                    'Fecha de entrega\ndel pedido',
                    fFecha.format(pedido.fechaEntrega),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            // TABLA
            _tablaProductos(pedido, fMon),
            pw.SizedBox(height: 12),

            // FILA INFERIOR
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: _cajaSeccion(
                    titulo: 'Entrega:',
                    contenido: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _filaCheck('Recoge en local', !pedido.entregaDomicilio),
                        _filaCheck('A domicilio', pedido.entregaDomicilio),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _cajaSeccion(
                    titulo: 'MÉTODO DE PAGO',
                    contenido: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _filaCheck('Efectivo', pedido.metodoPago == 'Efectivo'),
                        _filaCheck(
                          'Transferencia',
                          pedido.metodoPago == 'Transferencia',
                        ),
                        _filaCheck('Tarjeta', pedido.metodoPago == 'Tarjeta'),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _cajaSeccion(
                    titulo: 'IMPORTE',
                    contenido: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        _filaImporte(
                          'Total',
                          fMon.format(granTotal),
                          bold: false,
                        ),
                        pw.SizedBox(height: 3),
                        _filaImporte(
                          'Anticipo',
                          fMon.format(pedido.anticipo),
                          bold: false,
                          color: AppPdfColors.textoSecundario,
                        ),
                        pw.Divider(color: AppPdfColors.borde, thickness: 0.6),
                        _filaImporte(
                          'SALDO',
                          fMon.format(pedido.resto),
                          bold: true,
                          color: AppPdfColors.textoPrimario,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),

            // EXTRAS
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: AppPdfColors.fondo,
                border: pw.Border.all(color: AppPdfColors.borde),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DETALLES EXTRA:',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: AppPdfColors.textoPrimario,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (pedido.color.isNotEmpty)
                        _chipDetalle('Color: ${pedido.color}'),
                      if ((pedido.relleno).isNotEmpty)
                        _chipDetalle('Relleno: ${pedido.relleno}'),
                      if (pedido.leyenda.isNotEmpty)
                        _chipDetalle('Leyenda: ${pedido.leyenda}'),
                      if (pedido.dibujo.isNotEmpty &&
                          pedido.dibujo != 'Sin dibujo')
                        _chipDetalle('Decoración: ${pedido.dibujo}'),
                      if (pedido.articulosExtras.isNotEmpty &&
                          pedido.articulosExtras != 'Ninguno')
                        _chipDetalle(
                          'Productos extra: ${pedido.articulosExtras}',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            pw.Spacer(),

            // PIE
            pw.Divider(color: AppPdfColors.oro, thickness: 0.8),
            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.Text(
                'Gracias por confiar en nosotros  -  Shely\'s Pastelería',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontStyle: pw.FontStyle.italic,
                  color: AppPdfColors.textoSecundario,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return pdf;
  }

  // ── FUNCIÓN 2: COMPARTIR COMO ARCHIVO PDF (Para el detalle de pedido) ──
  static Future<void> generarYCompartirNota(Pedido pedido) async {
    final pdf = await _crearDocumentoPdf(pedido);
    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/Nota_ShelysPasteleria_${pedido.cliente.replaceAll(' ', '_')}.pdf',
    );
    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: "Aqui tu comprobante de pedido en Shely's Pastelería ",
      ),
    );
  }

  // ── FUNCIÓN 3: SUBIR A INTERNET PARA ENVIAR LINK POR WHATSAPP ──
  static Future<String?> generarYSubirNotaImagen(Pedido pedido) async {
    final pdf = await _crearDocumentoPdf(pedido);

    try {
      final pdfBytes = await pdf.save();
      Uint8List? imageBytes;
      await for (var page in Printing.raster(pdfBytes, pages: [0], dpi: 200)) {
        imageBytes = await page.toPng();
        break;
      }

      if (imageBytes == null) return null;

      final base64Image = base64Encode(imageBytes);
      final urlApi = Uri.parse('https://api.imgbb.com/1/upload');

      // COLOCA AQUÍ TU API KEY
      final response = await http.post(
        urlApi,
        body: {'key': '6bcd03448354931b679885c2e2fff147', 'image': base64Image},
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        return jsonResponse['data']['url'];
      }
    } catch (e) {
      print("Error subiendo imagen: $e");
    }
    return null;
  }

  // ══════════════════════════════════════════════
  // WIDGETS AUXILIARES
  // ══════════════════════════════════════════════
  static pw.Widget _iconoCuadro(PdfColor color) {
    return pw.Container(
      width: 8,
      height: 8,
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
      ),
    );
  }

  static pw.Widget _campoFila(String etiqueta, String valor) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: AppPdfColors.borde),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 90,
            padding: const pw.EdgeInsets.symmetric(vertical: 9, horizontal: 10),
            decoration: const pw.BoxDecoration(
              color: AppPdfColors.seleccionado,
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(4),
                bottomLeft: pw.Radius.circular(4),
              ),
            ),
            child: pw.Text(
              etiqueta,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: AppPdfColors.textoPrimario,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10),
              child: pw.Text(
                valor,
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _campoDuplo(String etiqueta, String valor) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: AppPdfColors.borde),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: const pw.BoxDecoration(
              color: AppPdfColors.seleccionado,
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(4),
                bottomLeft: pw.Radius.circular(4),
              ),
            ),
            child: pw.Text(
              etiqueta,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: AppPdfColors.textoPrimario,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 8),
              child: pw.Text(
                valor,
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tablaProductos(Pedido pedido, NumberFormat f) {
    final double costoPastel =
        pedido.total -
        pedido.flete -
        (pedido.requiereBase ? pedido.importeBase : 0);

    final filas = <Map<String, String>>[
      {
        'cant': '1',
        'producto':
            'Pastel ${pedido.tamano} personas'
            '${pedido.relleno.isNotEmpty ? "  -  Relleno: ${pedido.relleno}" : ""}'
            '${pedido.color.isNotEmpty ? "  -  Color: ${pedido.color}" : ""}',
        'pu': f.format(costoPastel),
        'importe': f.format(costoPastel),
      },
      if (pedido.flete > 0)
        {
          'cant': '1',
          'producto': 'Flete (envío a domicilio)',
          'pu': f.format(pedido.flete),
          'importe': f.format(pedido.flete),
        },
      if (pedido.requiereBase && pedido.importeBase > 0)
        {
          'cant': '1',
          'producto': 'Depósito por la base',
          'pu': f.format(pedido.importeBase),
          'importe': f.format(pedido.importeBase),
        },
      if (pedido.articulosExtras.isNotEmpty &&
          pedido.articulosExtras != 'Ninguno')
        {
          'cant': '1',
          'producto': 'Extras: ${pedido.articulosExtras}',
          'pu': '-',
          'importe': '-',
        },
    ];

    final filasVacias = (3 - filas.length).clamp(0, 3);

    return pw.Table(
      border: pw.TableBorder.all(color: AppPdfColors.borde, width: 0.6),
      columnWidths: {
        0: const pw.FixedColumnWidth(55),
        1: const pw.FlexColumnWidth(),
        2: const pw.FixedColumnWidth(75),
        3: const pw.FixedColumnWidth(80),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: AppPdfColors.seleccionado),
          children: [
            _th('CANTIDAD'),
            _th('PRODUCTO / DESCRIPCIÓN'),
            _th('P.U.'),
            _th('IMPORTE'),
          ],
        ),
        ...filas.map(
          (r) => pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.white),
            children: [
              _td(r['cant']!, center: true),
              _td(r['producto']!),
              _td(r['pu']!, center: true),
              _td(r['importe']!, center: true),
            ],
          ),
        ),
        ...List.generate(
          filasVacias,
          (_) => pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.white),
            children: List.generate(4, (_) => _td('')),
          ),
        ),
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            _td('', center: true),
            _td('Anticipo recibido', color: AppPdfColors.textoSecundario, bold: true),
            _td('', center: true),
            _td(
              '- ${f.format(pedido.anticipo)}',
              center: true,
              color: AppPdfColors.textoSecundario,
              bold: true,
            ),
          ],
        ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: AppPdfColors.seleccionado),
          children: [
            _td('', center: true),
            _td('SALDO PENDIENTE (TOTAL A ABONAR)', bold: true, color: AppPdfColors.textoPrimario),
            _td('', center: true),
            _td(
              f.format(pedido.resto),
              center: true,
              bold: true,
              color: AppPdfColors.textoPrimario,
              fontSize: 11,
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _th(String texto) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 6),
    child: pw.Text(
      texto,
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: AppPdfColors.textoPrimario,
      ),
    ),
  );

  static pw.Widget _td(
    String texto, {
    bool center = false,
    bool bold = false,
    PdfColor color = PdfColors.black,
    double fontSize = 9,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 6),
    child: pw.Text(
      texto,
      textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
      style: pw.TextStyle(
        fontSize: fontSize,
        color: color,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );

  static pw.Widget _cajaSeccion({
    required String titulo,
    required pw.Widget contenido,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: AppPdfColors.borde),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: AppPdfColors.textoPrimario,
            ),
          ),
          pw.SizedBox(height: 7),
          contenido,
        ],
      ),
    );
  }

  static pw.Widget _filaCheck(String texto, bool marcado) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        children: [
          pw.Container(
            width: 11,
            height: 11,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              border: pw.Border.all(color: AppPdfColors.textoSecundario, width: 0.8),
              color: marcado ? AppPdfColors.seleccionado : PdfColors.white,
            ),
            child: marcado
                ? pw.Center(
                    child: pw.Container(
                      width: 5,
                      height: 5,
                      decoration: const pw.BoxDecoration(
                        color: AppPdfColors.textoPrimario,
                        shape: pw.BoxShape.circle,
                      ),
                    ),
                  )
                : null,
          ),
          pw.SizedBox(width: 5),
          pw.Text(
            texto,
            style: pw.TextStyle(
              fontSize: 9,
              color: marcado ? AppPdfColors.textoPrimario : PdfColors.grey,
              fontWeight: marcado ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _filaImporte(
    String label,
    String valor, {
    bool bold = false,
    PdfColor color = PdfColors.black,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 9, color: AppPdfColors.textoSecundario)),
        pw.Text(
          valor,
          style: pw.TextStyle(
            fontSize: bold ? 11 : 9,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color,
          ),
        ),
      ],
    );
  }

  static pw.Widget _chipDetalle(String texto) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: pw.BoxDecoration(
        color: AppPdfColors.seleccionado,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
        border: pw.Border.all(color: AppPdfColors.borde, width: 0.5),
      ),
      child: pw.Text(texto, style: pw.TextStyle(fontSize: 8, color: AppPdfColors.textoPrimario)),
    );
  }
}
