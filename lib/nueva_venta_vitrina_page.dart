import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'venta_vitrina.dart';
import 'vitrina_repository.dart';
import 'theme/app_colors.dart';

class NuevaVentaVitrinaPage extends StatefulWidget {
  final VentaVitrina? ventaParaEditar;
  const NuevaVentaVitrinaPage({super.key, this.ventaParaEditar});

  @override
  State<NuevaVentaVitrinaPage> createState() => _NuevaVentaVitrinaPageState();
}

class _NuevaVentaVitrinaPageState extends State<NuevaVentaVitrinaPage> {
  DateTime _fecha = DateTime.now();
  final List<ItemVitrina> _items = [];
  final _notasController = TextEditingController();

  bool get _esModoEdicion => widget.ventaParaEditar != null;

  @override
  void initState() {
    super.initState();
    if (_esModoEdicion) {
      final v = widget.ventaParaEditar!;
      _fecha = v.fecha;
      _notasController.text = v.notas;
      _items.addAll(
        v.items.map(
          (i) => ItemVitrina(
            nombre: i.nombre,
            cantidad: i.cantidad,
            precio: i.precio,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _notasController.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0, (s, i) => s + i.subtotal);

  void _mostrarGlobo(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _mostrarDialogoAgregarItem() {
    String? productoSeleccionado;
    final cantidadCtrl = TextEditingController(text: '1');
    final precioCtrl = TextEditingController();
    final nuevoCtrl = TextEditingController();
    bool agregandoNuevo = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Agregar producto',
            style: TextStyle(
              color: AppColors.textoPrimario,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Catálogo existente
                if (!agregandoNuevo) ...[
                  const Text(
                    'Selecciona producto:',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...VitrinaRepository.catalogo.map(
                    (prod) => RadioListTile<String>(
                      dense: true,
                      title: Text(prod, style: const TextStyle(fontSize: 13)),
                      value: prod,
                      groupValue: productoSeleccionado,
                      activeColor: AppColors.vino,
                      onChanged: (v) => setDlg(() => productoSeleccionado = v),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setDlg(() => agregandoNuevo = true),
                    icon: const Icon(Icons.add, color: AppColors.vino),
                    label: const Text(
                      'Agregar nuevo producto',
                      style: TextStyle(color: AppColors.vino),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: nuevoCtrl,
                    autofocus: true,
                    decoration: _inputDeco(
                      'Nombre del nuevo producto',
                      Icons.cake,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setDlg(() => agregandoNuevo = false),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.textoSecundario,
                    ),
                    label: const Text(
                      'Volver al catálogo',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                  ),
                ],

                const Divider(),
                const SizedBox(height: 4),

                // Cantidad y precio
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cantidadCtrl,
                        keyboardType: TextInputType.number,
                        decoration: _inputDeco('Cantidad', Icons.numbers),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: precioCtrl,
                        keyboardType: TextInputType.number,
                        decoration: _inputDeco('Precio \$', Icons.attach_money),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.vino,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                final nombre = agregandoNuevo
                    ? nuevoCtrl.text.trim()
                    : productoSeleccionado;
                final cantidad = int.tryParse(cantidadCtrl.text) ?? 1;
                final precio = double.tryParse(precioCtrl.text) ?? 0.0;

                if (nombre == null || nombre.isEmpty) {
                  _mostrarGlobo(
                    'Selecciona o escribe un producto',
                    AppColors.pendiente,
                  );
                  return;
                }
                if (precio <= 0) {
                  _mostrarGlobo(
                    'Ingresa un precio válido',
                    AppColors.pendiente,
                  );
                  return;
                }

                // Guardar en catálogo si es nuevo
                if (agregandoNuevo && nombre.isNotEmpty) {
                  VitrinaRepository.agregarProductoCatalogo(nombre);
                }

                setState(() {
                  _items.add(
                    ItemVitrina(
                      nombre: nombre,
                      cantidad: cantidad,
                      precio: precio,
                    ),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
  }

  void _guardar() {
    if (_items.isEmpty) {
      _mostrarGlobo('Agrega al menos un producto', AppColors.pendiente);
      return;
    }

    if (_esModoEdicion) {
      final v = widget.ventaParaEditar!;
      v.fecha = _fecha;
      v.notas = _notasController.text;
      v.items
        ..clear()
        ..addAll(_items);
      VitrinaRepository.guardar();
      _mostrarGlobo('Venta actualizada', AppColors.listo);
    } else {
      VitrinaRepository.agregarVenta(
        VentaVitrina(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fecha: _fecha,
          items: _items,
          notas: _notasController.text,
        ),
      );
      _mostrarGlobo('Venta registrada', AppColors.listo);
    }

    Navigator.pop(context, true);
  }

  InputDecoration _inputDeco(String label, IconData icono) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icono, color: AppColors.textoSecundario, size: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.vino, width: 2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.borde),
    ),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  );

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 100 + topPadding,
            floating: true,
            snap: true,
            pinned: false,
            elevation: 0,
            scrolledUnderElevation: 0,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            leading: const BackButton(color: Colors.white),
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.vino, AppColors.cereza],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _esModoEdicion ? 'Editar Venta' : 'Nueva Venta',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            "Vitrina Shely's Pastelería",
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── FECHA ────────────────────────────
                _seccionTitulo('Fecha de venta', Icons.calendar_today),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _fecha,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (p != null) setState(() => _fecha = p);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          color: AppColors.textoSecundario,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${_fecha.day}/${_fecha.month}/${_fecha.year}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoPrimario,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: AppColors.textoSecundario,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── PRODUCTOS ────────────────────────
                _seccionTitulo('Productos vendidos', Icons.cake),
                const SizedBox(height: 8),

                if (_items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: const Center(
                      child: Text(
                        'Sin productos aún.\nToca + para agregar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textoSecundario),
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: Column(
                      children: _items.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        return Column(
                          children: [
                            ListTile(
                              title: Text(
                                item.nombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoPrimario,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                '${item.cantidad} × \$${item.precio.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.textoSecundario,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '\$${item.subtotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _items.removeAt(i)),
                                    child: const Icon(
                                      Icons.close,
                                      color: AppColors.error,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < _items.length - 1)
                              Divider(
                                color: AppColors.borde.withValues(alpha: 0.5),
                                height: 1,
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 10),

                // Botón agregar producto
                OutlinedButton.icon(
                  onPressed: _mostrarDialogoAgregarItem,
                  icon: const Icon(Icons.add, color: AppColors.vino),
                  label: const Text(
                    'Agregar producto',
                    style: TextStyle(color: AppColors.vino),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.vino),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),

                const SizedBox(height: 16),

                // ── TOTAL ────────────────────────────
                if (_items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.seleccionado.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL DE LA VENTA',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoPrimario,
                          ),
                        ),
                        Text(
                          '\$${_total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.listo,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // ── NOTAS ────────────────────────────
                _seccionTitulo('Notas (opcional)', Icons.notes),
                const SizedBox(height: 8),
                TextField(
                  controller: _notasController,
                  maxLines: 2,
                  decoration: _inputDeco(
                    'Ej: día festivo, oferta especial...',
                    Icons.notes,
                  ),
                ),

                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _guardar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cereza,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _esModoEdicion ? 'GUARDAR CAMBIOS' : 'REGISTRAR VENTA',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _seccionTitulo(String titulo, IconData icono) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.seleccionado,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icono, color: AppColors.oroTexto, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Divider(color: AppColors.borde, thickness: 1)),
      ],
    );
  }
}
