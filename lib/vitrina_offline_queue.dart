import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'venta_vitrina.dart';

class VitrinaOfflineQueue {
  static const _key = 'offline_queue_ventas';

  static Future<void> encolar(VentaVitrina venta) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = await obtenerTodos();
    lista.removeWhere((v) => v.id == venta.id);
    lista.add(venta);
    await prefs.setString(
      _key,
      jsonEncode(lista.map((v) => v.toJson()).toList()),
    );
  }

  static Future<List<VentaVitrina>> obtenerTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null) return [];
    final lista = jsonDecode(json) as List;
    return lista.map((e) => VentaVitrina.fromJson(e)).toList();
  }

  static Future<void> eliminar(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = await obtenerTodos();
    lista.removeWhere((v) => v.id == id);
    await prefs.setString(
      _key,
      jsonEncode(lista.map((v) => v.toJson()).toList()),
    );
  }

  static Future<bool> tienePendientes() async {
    final lista = await obtenerTodos();
    return lista.isNotEmpty;
  }

  static Future<void> limpiar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
