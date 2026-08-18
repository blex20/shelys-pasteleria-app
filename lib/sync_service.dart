import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'firestore_service.dart';
import 'offline_queue.dart';

class SyncService {
  static StreamSubscription? _sub;
  static bool _sincronizando = false;

  /// Inicia el monitor de conectividad
  static void iniciar() {
    _sub = Connectivity().onConnectivityChanged.listen((results) {
      final conectado = results.any((r) => r != ConnectivityResult.none);
      if (conectado) {
        sincronizarCola();
      }
    });
    // Intentar sincronizar al arrancar
    sincronizarCola();
  }

  static void detener() {
    _sub?.cancel();
  }

  /// Sube todos los pedidos de la cola offline a Firestore
  static Future<void> sincronizarCola() async {
    if (_sincronizando) return;
    _sincronizando = true;

    try {
      final pendientes = await OfflineQueue.obtenerTodos();
      for (final pedido in pendientes) {
        try {
          await FirestoreService.guardarPedido(pedido);
          await OfflineQueue.eliminar(pedido.fechaRegistro);
        } catch (_) {
          // Si falla uno, continúa con los demás
        }
      }
    } finally {
      _sincronizando = false;
    }
  }

  /// Verifica si hay conexión a internet en este momento
  static Future<bool> hayConexion() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }
}
