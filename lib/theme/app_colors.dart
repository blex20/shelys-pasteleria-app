import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';

/// Paleta de Shely's Pastelería.
/// Regla: el oro brillante SOLO sobre fondos oscuros (vino/negro).
/// Sobre fondos claros se usa oroTexto, que sí tiene contraste.
class AppColors {
  // --- Marca ---
  static const vino = Color(0xFF5E0B24);
  static const vinoProfundo = Color(0xFF3D0616);
  static const negro = Color(0xFF1A1512);

  static const oro = Color(0xFFC9A227);
  static const oroClaro = Color(0xFFE8CE7A);
  static const oroTexto = Color(0xFF8A6410); // legible sobre crema
  static const cereza = Color(0xFFA81325);

  // --- Superficies ---
  static const fondo = Color(0xFFF7F1E8);
  static const superficie = Color(0xFFFFFFFF);
  static const superficieCrema = Color(0xFFF2E8D5);
  static const seleccionado = Color(0xFFEADFC4);
  static const borde = Color(0xFFE3D7C0);

  // --- Texto ---
  static const textoPrimario = Color(0xFF1A1512);
  static const textoSecundario = Color(0xFF7D7266);
  static const textoSobreVino = Color(0xFFF7F1E8);

  // --- Estados (funcionales, fuera de la paleta de marca) ---
  static const pendiente = Color(0xFFB07A0C);
  static const listo = Color(0xFF2F6B3F);
  static const entregado = Color(0xFF5A6B5F);
  static const error = Color(0xFFA81325);

  /// Degradado metálico del FAB y detalles dorados.
  static const gradienteOro = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8CE7A), Color(0xFFC9A227), Color(0xFFA5811C)],
    stops: [0.0, 0.5, 1.0],
  );

  /// Degradado sutil de la cabecera (vino a vino profundo).
  static const gradienteVino = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF5E0B24), Color(0xFF4A0819)],
  );
}

/// Misma paleta, en el tipo `PdfColor` del paquete `pdf`, para usarse en
/// `pdf_helper.dart` al generar la nota de pedido.
class AppPdfColors {
  AppPdfColors._();

  static const fondo = PdfColor.fromInt(0xFFF7F1E8);
  static const borde = PdfColor.fromInt(0xFFE3D7C0);
  static const seleccionado = PdfColor.fromInt(0xFFEADFC4);
  static const vino = PdfColor.fromInt(0xFF5E0B24);
  static const oro = PdfColor.fromInt(0xFFC9A227);
  static const textoPrimario = PdfColor.fromInt(0xFF1A1512);
  static const textoSecundario = PdfColor.fromInt(0xFF7D7266);
}
