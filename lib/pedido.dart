class Pedido {
  String cliente;
  String telefono;
  bool entregaDomicilio;
  String? direccion;
  DateTime fechaRegistro;
  DateTime fechaEntrega;
  String tamano;
  String color;
  String relleno;
  String leyenda;
  String dibujo;
  bool requiereBase;
  double importeBase;
  double flete;
  double total;
  double anticipo;
  double resto;
  String articulosExtras;
  String? imagenPath;
  String metodoPago;
  String? firestoreId; // ← NUEVO

  bool isCancelado;
  bool isBorrador;
  bool isRealizado;
  bool isEntregado;
  bool isArchivado;
  bool baseDevuelta;

  Pedido({
    required this.cliente,
    required this.telefono,
    required this.entregaDomicilio,
    this.direccion,
    required this.fechaRegistro,
    required this.fechaEntrega,
    required this.tamano,
    required this.color,
    required this.relleno,
    required this.leyenda,
    required this.dibujo,
    required this.requiereBase,
    required this.importeBase,
    this.flete = 0.0,
    required this.total,
    required this.anticipo,
    required this.resto,
    required this.articulosExtras,
    this.imagenPath,
    this.metodoPago = 'Efectivo',
    this.firestoreId, // ← NUEVO
    this.isCancelado = false,
    this.isBorrador = false,
    this.isRealizado = false,
    this.isEntregado = false,
    this.isArchivado = false,
    this.baseDevuelta = false,
  });

  Map<String, dynamic> toJson() => {
    'cliente': cliente,
    'telefono': telefono,
    'entregaDomicilio': entregaDomicilio,
    'direccion': direccion,
    'fechaRegistro': fechaRegistro.toIso8601String(),
    'fechaEntrega': fechaEntrega.toIso8601String(),
    'tamano': tamano,
    'color': color,
    'relleno': relleno,
    'leyenda': leyenda,
    'dibujo': dibujo,
    'requiereBase': requiereBase,
    'importeBase': importeBase,
    'flete': flete,
    'total': total,
    'anticipo': anticipo,
    'resto': resto,
    'articulosExtras': articulosExtras,
    'imagenPath': imagenPath,
    'metodoPago': metodoPago,
    'firestoreId': firestoreId, // ← NUEVO
    'isCancelado': isCancelado,
    'isBorrador': isBorrador,
    'isRealizado': isRealizado,
    'isEntregado': isEntregado,
    'isArchivado': isArchivado,
    'baseDevuelta': baseDevuelta,
  };

  factory Pedido.fromJson(Map<String, dynamic> json) => Pedido(
    cliente: json['cliente'] ?? 'Sin nombre',
    telefono: json['telefono'] ?? '',
    entregaDomicilio: json['entregaDomicilio'] ?? false,
    direccion: json['direccion'],
    fechaRegistro: DateTime.parse(
      json['fechaRegistro'] ?? DateTime.now().toIso8601String(),
    ),
    fechaEntrega: DateTime.parse(
      json['fechaEntrega'] ?? DateTime.now().toIso8601String(),
    ),
    tamano: json['tamano'] ?? '',
    color: json['color'] ?? '',
    relleno: json['relleno'] ?? '',
    leyenda: json['leyenda'] ?? '',
    dibujo: json['dibujo'] ?? '',
    requiereBase: json['requiereBase'] ?? false,
    importeBase: (json['importeBase'] ?? 0.0).toDouble(),
    flete: (json['flete'] ?? 0.0).toDouble(),
    total: (json['total'] ?? 0.0).toDouble(),
    anticipo: (json['anticipo'] ?? 0.0).toDouble(),
    resto: (json['resto'] ?? 0.0).toDouble(),
    articulosExtras: json['articulosExtras'] ?? '',
    imagenPath: json['imagenPath'],
    metodoPago: json['metodoPago'] ?? 'Efectivo',
    firestoreId: json['firestoreId'], // ← NUEVO
    isCancelado: json['isCancelado'] ?? false,
    isBorrador: json['isBorrador'] ?? false,
    isRealizado: json['isRealizado'] ?? false,
    isEntregado: json['isEntregado'] ?? false,
    isArchivado: json['isArchivado'] ?? false,
    baseDevuelta: json['baseDevuelta'] ?? false,
  );
}
