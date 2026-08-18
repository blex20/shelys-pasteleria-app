import 'package:cloud_firestore/cloud_firestore.dart';
import 'pedido.dart';
import 'venta_vitrina.dart';

class FirestoreService {
  static final _db = FirebaseFirestore.instance;
  static const _colPedidos = 'pedidos';
  static const _colVentas = 'ventas_vitrina';

  // ══════════════════════════════════════════════
  // PEDIDOS
  // ══════════════════════════════════════════════

  static Stream<List<Pedido>> streamPedidos() {
    return _db
        .collection(_colPedidos)
        .orderBy('fechaEntrega')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) =>
                    Pedido.fromJson({...doc.data(), 'firestoreId': doc.id}),
              )
              .toList(),
        );
  }

  static Future<void> guardarPedido(Pedido pedido) async {
    final data = pedido.toJson();
    if (pedido.firestoreId != null && pedido.firestoreId!.isNotEmpty) {
      await _db.collection(_colPedidos).doc(pedido.firestoreId).set(data);
    } else {
      final ref = await _db.collection(_colPedidos).add(data);
      pedido.firestoreId = ref.id;
      await ref.update({'firestoreId': ref.id});
    }
  }

  static Future<void> eliminarPedido(Pedido pedido) async {
    if (pedido.firestoreId != null && pedido.firestoreId!.isNotEmpty) {
      await _db.collection(_colPedidos).doc(pedido.firestoreId).delete();
    }
  }

  static Future<void> actualizarCamposPedido(
    Pedido pedido,
    Map<String, dynamic> campos,
  ) async {
    if (pedido.firestoreId != null && pedido.firestoreId!.isNotEmpty) {
      await _db.collection(_colPedidos).doc(pedido.firestoreId).update(campos);
    } else {
      await guardarPedido(pedido);
    }
  }

  // ══════════════════════════════════════════════
  // VENTAS VITRINA
  // ══════════════════════════════════════════════

  static Stream<List<VentaVitrina>> streamVentas() {
    return _db
        .collection(_colVentas)
        .orderBy('fecha', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => VentaVitrina.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  static Future<void> guardarVenta(VentaVitrina venta) async {
    final data = venta.toJson();
    await _db.collection(_colVentas).doc(venta.id).set(data);
  }

  static Future<void> eliminarVenta(String id) async {
    await _db.collection(_colVentas).doc(id).delete();
  }
}
