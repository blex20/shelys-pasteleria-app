class VentaVitrina {
  String id;
  DateTime fecha;
  List<ItemVitrina> items;
  String notas;

  VentaVitrina({
    required this.id,
    required this.fecha,
    required this.items,
    this.notas = '',
  });

  double get total => items.fold(0, (s, i) => s + i.subtotal);

  Map<String, dynamic> toJson() => {
    'id': id,
    'fecha': fecha.toIso8601String(),
    'items': items.map((i) => i.toJson()).toList(),
    'notas': notas,
  };

  factory VentaVitrina.fromJson(Map<String, dynamic> json) => VentaVitrina(
    id: json['id'] ?? '',
    fecha: DateTime.parse(json['fecha']),
    items: (json['items'] as List? ?? [])
        .map((i) => ItemVitrina.fromJson(i))
        .toList(),
    notas: json['notas'] ?? '',
  );
}

class ItemVitrina {
  String nombre;
  int cantidad;
  double precio;

  ItemVitrina({
    required this.nombre,
    required this.cantidad,
    required this.precio,
  });

  double get subtotal => cantidad * precio;

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'cantidad': cantidad,
    'precio': precio,
  };

  factory ItemVitrina.fromJson(Map<String, dynamic> json) => ItemVitrina(
    nombre: json['nombre'] ?? '',
    cantidad: json['cantidad'] ?? 1,
    precio: (json['precio'] ?? 0.0).toDouble(),
  );
}
