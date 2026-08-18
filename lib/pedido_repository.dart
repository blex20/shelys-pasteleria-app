import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pedido.dart';
import 'notification_helper.dart';
import 'firestore_service.dart';
import 'offline_queue.dart';
import 'sync_service.dart';

class PedidoRepository {
  static List<Pedido> _pedidos = [];
  static List<Pedido> get pedidos => _pedidos;

  static List<Pedido> get pedidosActivos =>
      _pedidos.where((p) => !p.isArchivado).toList();

  static List<Pedido> get pedidosArchivados {
    final archivados = _pedidos.where((p) => p.isArchivado).toList();
    archivados.sort((a, b) => b.fechaEntrega.compareTo(a.fechaEntrega));
    return archivados;
  }

  static Stream<List<Pedido>> streamPedidos() {
    return FirestoreService.streamPedidos();
  }

  static Future<void> cargarPedidos() async {
    // Carga local como caché inicial mientras llega Firestore
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('mis_pedidos');
    if (json != null) {
      final lista = jsonDecode(json) as List;
      _pedidos = lista.map((e) => Pedido.fromJson(e)).toList();
      _procesarAutoArchivado();
    }
    // Inicia sincronización de cola offline
    SyncService.iniciar();
  }

  static void actualizarDesdeFirestore(List<Pedido> pedidosNuevos) {
    _pedidos = pedidosNuevos;
    _procesarAutoArchivado();
    _guardarCacheLocal(); // Mantiene caché local actualizado
  }

  static void _procesarAutoArchivado() {
    final hoy = DateTime.now();
    final hoyDia = DateTime(hoy.year, hoy.month, hoy.day);
    bool huboCambios = false;
    for (final p in _pedidos) {
      if (p.isEntregado && !p.isArchivado) {
        final fechaDia = DateTime(
          p.fechaEntrega.year,
          p.fechaEntrega.month,
          p.fechaEntrega.day,
        );
        if (hoyDia.isAfter(fechaDia)) {
          p.isArchivado = true;
          huboCambios = true;
        }
      }
    }
    if (huboCambios) guardarEnTelefono();
  }

  /// Guarda en caché local (rápido, siempre funciona)
  static Future<void> _guardarCacheLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'mis_pedidos',
      jsonEncode(_pedidos.map((p) => p.toJson()).toList()),
    );
  }

  /// Guarda en caché local + intenta subir a Firestore
  /// Si no hay internet, encola para sincronizar después
  static Future<GuardadoResultado> guardarEnTelefono({
    Pedido? pedidoAfectado,
  }) async {
    // 1. Siempre guardar en caché local primero
    await _guardarCacheLocal();

    if (pedidoAfectado == null) return GuardadoResultado.localOk;

    // 2. Intentar subir a Firestore
    try {
      await FirestoreService.guardarPedido(
        pedidoAfectado,
      ).timeout(const Duration(seconds: 8));
      await NotificationHelper.programarAvisos(pedidoAfectado);
      return GuardadoResultado.cloudOk;
    } catch (_) {
      // 3. Si falla, encolar para sincronizar cuando haya internet
      await OfflineQueue.encolar(pedidoAfectado);
      await NotificationHelper.programarAvisos(pedidoAfectado);
      return GuardadoResultado.encolado;
    }
  }

  /// Agrega un pedido con protección completa
  static Future<GuardadoResultado> agregarPedido(Pedido pedido) async {
    _pedidos.add(pedido);
    reordenarSinGuardar();

    // Guardar en local inmediatamente
    await _guardarCacheLocal();

    // Intentar Firestore
    try {
      await FirestoreService.guardarPedido(
        pedido,
      ).timeout(const Duration(seconds: 8));
      await NotificationHelper.notificarNuevoPedido(pedido);
      await NotificationHelper.programarAvisos(pedido);
      return GuardadoResultado.cloudOk;
    } catch (_) {
      // Encolar si falla
      await OfflineQueue.encolar(pedido);
      await NotificationHelper.notificarNuevoPedido(pedido);
      await NotificationHelper.programarAvisos(pedido);
      return GuardadoResultado.encolado;
    }
  }

  /// Elimina con protección — solo si Firestore confirma
  static Future<bool> eliminarPedido(Pedido pedido) async {
    try {
      // Primero eliminar de Firestore
      await FirestoreService.eliminarPedido(
        pedido,
      ).timeout(const Duration(seconds: 8));

      // Solo si Firestore confirmó, eliminar local
      await NotificationHelper.cancelarAvisos(pedido);
      _pedidos.remove(pedido);
      await _guardarCacheLocal();
      return true;
    } catch (_) {
      // Si no hay conexión, NO eliminar — es demasiado peligroso
      return false;
    }
  }

  static void reordenarSinGuardar() {
    _pedidos.sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
  }

  static void reordenarPedidos() {
    reordenarSinGuardar();
    _guardarCacheLocal();
  }
}

/// Resultado del intento de guardado
enum GuardadoResultado {
  cloudOk, // Guardado en Firestore exitosamente
  localOk, // Solo guardado local (sin pedido específico)
  encolado, // Sin internet — encolado para sincronizar después
  error, // Error inesperado
}
