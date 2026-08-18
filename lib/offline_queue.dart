import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pedido.dart';

/// Cola local de pedidos pendientes de subir a Firestore
class OfflineQueue {
  static const _key = 'offline_queue_pedidos';

  /// Agrega un pedido a la cola offline
  static Future<void> encolar(Pedido pedido) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = await obtenerTodos();
    // Evitar duplicados por firestoreId o fechaRegistro
    lista.removeWhere(
      (p) => p.fechaRegistro.isAtSameMomentAs(pedido.fechaRegistro),
    );
    lista.add(pedido);
    await prefs.setString(
      _key,
      jsonEncode(lista.map((p) => p.toJson()).toList()),
    );
  }

  /// Obtiene todos los pedidos en cola
  static Future<List<Pedido>> obtenerTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null) return [];
    final lista = jsonDecode(json) as List;
    return lista.map((e) => Pedido.fromJson(e)).toList();
  }

  /// Elimina un pedido de la cola (ya se sincronizó)
  static Future<void> eliminar(DateTime fechaRegistro) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = await obtenerTodos();
    lista.removeWhere((p) => p.fechaRegistro.isAtSameMomentAs(fechaRegistro));
    await prefs.setString(
      _key,
      jsonEncode(lista.map((p) => p.toJson()).toList()),
    );
  }

  /// ¿Hay pedidos pendientes de sincronizar?
  static Future<bool> tienePendientes() async {
    final lista = await obtenerTodos();
    return lista.isNotEmpty;
  }

  static Future<void> limpiar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
