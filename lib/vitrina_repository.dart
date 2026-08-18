import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'venta_vitrina.dart';

class VitrinaRepository {
  static List<VentaVitrina> _ventas = [];
  static List<VentaVitrina> get ventas => _ventas;

  // Catálogo de productos
  static List<String> _catalogo = [
    'Pastel chico (15 porciones)',
    'Pastel mediano (23 porciones)',
    'Pastel grande (30 porciones)',
  ];
  static List<String> get catalogo => _catalogo;

  static Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final String? ventasJson = prefs.getString('ventas_vitrina');
    final String? catalogoJson = prefs.getString('catalogo_vitrina');

    if (ventasJson != null) {
      final List<dynamic> lista = jsonDecode(ventasJson);
      _ventas = lista.map((v) => VentaVitrina.fromJson(v)).toList();
    }
    if (catalogoJson != null) {
      _catalogo = List<String>.from(jsonDecode(catalogoJson));
    }
  }

  static Future<void> guardar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'ventas_vitrina',
      jsonEncode(_ventas.map((v) => v.toJson()).toList()),
    );
    await prefs.setString('catalogo_vitrina', jsonEncode(_catalogo));
  }

  static void agregarVenta(VentaVitrina venta) {
    _ventas.add(venta);
    _ventas.sort((a, b) => b.fecha.compareTo(a.fecha));
    guardar();
  }

  static void eliminarVenta(String id) {
    _ventas.removeWhere((v) => v.id == id);
    guardar();
  }

  static void agregarProductoCatalogo(String nombre) {
    if (!_catalogo.contains(nombre)) {
      _catalogo.add(nombre);
      guardar();
    }
  }

  static void eliminarProductoCatalogo(String nombre) {
    _catalogo.remove(nombre);
    guardar();
  }

  // Ventas filtradas por rango de fecha
  static List<VentaVitrina> ventasEnRango(DateTime desde, DateTime hasta) {
    return _ventas
        .where(
          (v) =>
              v.fecha.isAfter(desde.subtract(const Duration(seconds: 1))) &&
              v.fecha.isBefore(hasta.add(const Duration(days: 1))),
        )
        .toList();
  }

  // Total de ingresos en un rango
  static double totalEnRango(DateTime desde, DateTime hasta) {
    return ventasEnRango(desde, hasta).fold(0, (s, v) => s + v.total);
  }
}
