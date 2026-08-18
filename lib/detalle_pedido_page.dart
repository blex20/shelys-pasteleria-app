import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'pedido.dart';
import 'pedido_repository.dart';
import 'nuevo_pedido_page.dart';
import 'pdf_helper.dart';
import 'theme/app_colors.dart';

class DetallePedidoPage extends StatefulWidget {
  final Pedido pedido;
  const DetallePedidoPage({super.key, required this.pedido});

  @override
  State<DetallePedidoPage> createState() => _DetallePedidoPageState();
}

class _DetallePedidoPageState extends State<DetallePedidoPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // ── COPIA LOCAL del pedido para reflejar cambios sin recargar ──
  late Pedido _pedido;

  @override
  void initState() {
    super.initState();
    // Trabajamos sobre el mismo objeto para que los cambios persistan
    _pedido = widget.pedido;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: AppColors.vino,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _mostrarGlobo(String mensaje, IconData icono, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icono, color: AppColors.textoSobreVino),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                mensaje,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _mostrarDialogoCancelar() {
    showDialog(
      context: context,
      builder: (ctx) => _dialogoElegante(
        ctx: ctx,
        icono: Icons.block_rounded,
        colorIcono: AppColors.pendiente,
        titulo: 'Cancelar Pedido',
        mensaje: '¿Estás seguro de que deseas cancelar este pedido?',
        textoCancelar: 'No, volver',
        textoConfirmar: 'Sí, cancelar',
        colorConfirmar: AppColors.pendiente,
        onConfirmar: () {
          setState(() => _pedido.isCancelado = true);
          PedidoRepository.guardarEnTelefono();
          Navigator.of(ctx).pop();
          _mostrarGlobo('Pedido cancelado', Icons.block, AppColors.pendiente);
        },
      ),
    );
  }

  void _mostrarDialogoEliminar() {
    showDialog(
      context: context,
      builder: (ctx) => _dialogoElegante(
        ctx: ctx,
        icono: Icons.delete_rounded,
        colorIcono: AppColors.error,
        titulo: 'Eliminar Pedido',
        mensaje: '¿Estás seguro? Esta acción no se puede deshacer.',
        textoCancelar: 'No, volver',
        textoConfirmar: 'Sí, eliminar',
        colorConfirmar: AppColors.error,
        onConfirmar: () {
          PedidoRepository.eliminarPedido(_pedido);
          Navigator.of(ctx).pop();
          Navigator.of(context).pop();
          _mostrarGlobo(
            'Pedido eliminado',
            Icons.delete_forever,
            AppColors.error,
          );
        },
      ),
    );
  }

  Widget _dialogoElegante({
    required BuildContext ctx,
    required IconData icono,
    required Color colorIcono,
    required String titulo,
    required String mensaje,
    required String textoCancelar,
    required String textoConfirmar,
    required Color colorConfirmar,
    required VoidCallback onConfirmar,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colorIcono.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: colorIcono, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textoPrimario,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.borde),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      textoCancelar,
                      style: const TextStyle(color: AppColors.textoSecundario),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onConfirmar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorConfirmar,
                      foregroundColor: AppColors.textoSobreVino,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: Text(
                      textoConfirmar,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _pedido;

    // ── CORRECCIÓN 1: recalcular resto siempre desde total - anticipo ──
    final double restoActual = p.total - p.anticipo;
    final double precioPastel = p.total - p.flete - p.importeBase;

    final fechaFormato = DateFormat(
      "dd 'de' MMMM, yyyy  •  hh:mm a",
      'es_ES',
    ).format(p.fechaEntrega);

    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── HEADER ──────────────────────────
            SliverAppBar(
              expandedHeight: p.imagenPath != null && p.imagenPath!.isNotEmpty
                  ? 280
                  : 160,
              pinned: true,
              backgroundColor: AppColors.vino,
              systemOverlayStyle: const SystemUiOverlayStyle(
                statusBarColor: AppColors.vino,
                statusBarIconBrightness: Brightness.light,
              ),
              leading: IconButton(
                icon: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.textoSobreVino.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: AppColors.textoSobreVino,
                    size: 16,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.textoSobreVino.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.share_rounded,
                      color: AppColors.textoSobreVino,
                      size: 18,
                    ),
                  ),
                  onPressed: () => PdfHelper.generarYCompartirNota(p),
                ),
                PopupMenuButton<String>(
                  icon: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.textoSobreVino.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.more_vert,
                      color: AppColors.textoSobreVino,
                      size: 18,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (valor) async {
                    if (valor == 'editar') {
                      final cambios = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NuevoPedidoPage(pedidoParaEditar: p),
                        ),
                      );
                      // ── CORRECCIÓN 1: refrescar pantalla
                      // con los nuevos valores del pedido ──
                      if (cambios == true && mounted) {
                        setState(() {
                          // _pedido apunta al mismo objeto
                          // editado, setState fuerza el rebuild
                        });
                      }
                    } else if (valor == 'archivar') {
                      setState(() => p.isArchivado = true);
                      PedidoRepository.guardarEnTelefono();
                      if (mounted) Navigator.pop(context);
                      _mostrarGlobo('Archivado', Icons.archive, Colors.indigo);
                    } else if (valor == 'cancelar') {
                      if (p.isCancelado) {
                        setState(() => p.isCancelado = false);
                        PedidoRepository.guardarEnTelefono();
                        _mostrarGlobo(
                          'Pedido restaurado',
                          Icons.restore,
                          AppColors.listo,
                        );
                      } else {
                        _mostrarDialogoCancelar();
                      }
                    } else if (valor == 'eliminar') {
                      _mostrarDialogoEliminar();
                    }
                  },
                  itemBuilder: (_) => [
                    _menuItem(
                      'editar',
                      Icons.edit_rounded,
                      'Editar pedido',
                      Colors.blue,
                    ),
                    _menuItem(
                      'archivar',
                      Icons.archive_rounded,
                      'Archivar',
                      Colors.indigo,
                    ),
                    _menuItem(
                      'cancelar',
                      p.isCancelado
                          ? Icons.restore_rounded
                          : Icons.block_rounded,
                      p.isCancelado ? 'Restaurar' : 'Cancelar',
                      p.isCancelado ? AppColors.listo : AppColors.pendiente,
                    ),
                    _menuItem(
                      'eliminar',
                      Icons.delete_rounded,
                      'Eliminar',
                      AppColors.error,
                    ),
                  ],
                ),
                const SizedBox(width: 4),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: p.imagenPath != null && p.imagenPath!.isNotEmpty
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PantallaFotoCompleta(
                                  rutaImagen: p.imagenPath!,
                                ),
                              ),
                            ),
                            child: Hero(
                              tag: p.imagenPath!,
                              child: Image.file(
                                File(p.imagenPath!),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.negro.withValues(alpha: 0.5),
                                  Colors.transparent,
                                  AppColors.negro.withValues(alpha: 0.8),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 20,
                            left: 20,
                            right: 20,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (p.isCancelado)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'CANCELADO',
                                      style: TextStyle(
                                        color: AppColors.textoSobreVino,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                Text(
                                  p.cliente,
                                  style: const TextStyle(
                                    color: AppColors.textoSobreVino,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  fechaFormato,
                                  style: TextStyle(
                                    color: AppColors.textoSobreVino
                                        .withValues(alpha: 0.8),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.vino, AppColors.cereza],
                          ),
                        ),
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (p.isCancelado)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'CANCELADO',
                                      style: TextStyle(
                                        color: AppColors.textoSobreVino,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                Text(
                                  p.cliente,
                                  style: const TextStyle(
                                    color: AppColors.textoSobreVino,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  fechaFormato,
                                  style: TextStyle(
                                    color: AppColors.textoSobreVino
                                        .withValues(alpha: 0.7),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ),

            // ── CORRECCIÓN 2: banner base usa baseDevuelta
            // del objeto en memoria Y persiste al tocarlo ──
            if (p.isEntregado && p.importeBase > 0 && !p.baseDevuelta)
              SliverToBoxAdapter(
                child: GestureDetector(
                  // ENCUENTRA el onTap del banner de base y reemplázalo completo:
                  onTap: () async {
                    setState(() {
                      p.baseDevuelta = true;
                    });
                    // Pasa pedidoAfectado para que suba a Firestore
                    await PedidoRepository.guardarEnTelefono(pedidoAfectado: p);
                    if (mounted) {
                      _mostrarGlobo(
                        'Base marcada como devuelta',
                        Icons.check_circle,
                        AppColors.listo,
                      );
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.error,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Base pendiente de devolución',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'Toca aquí para marcar como devuelta '
                                '— \$${p.importeBase.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.error,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // ── CONTENIDO ────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // CLIENTE
                  _seccionTitulo('Cliente', Icons.person_rounded),
                  const SizedBox(height: 10),
                  _tarjeta([
                    _filaInfo(Icons.person_rounded, 'Nombre', p.cliente),
                    _divider(),
                    _filaInfo(
                      Icons.phone_rounded,
                      'Teléfono',
                      p.telefono.isEmpty ? '—' : p.telefono,
                    ),
                    _divider(),
                    _filaInfo(
                      p.entregaDomicilio
                          ? Icons.local_shipping_rounded
                          : Icons.storefront_rounded,
                      'Entrega',
                      p.entregaDomicilio ? 'A domicilio' : 'Recoge en local',
                    ),
                    if (p.entregaDomicilio) ...[
                      _divider(),
                      _filaInfo(
                        Icons.location_on_rounded,
                        'Dirección',
                        p.direccion ?? '—',
                      ),
                    ],
                  ]),

                  const SizedBox(height: 20),

                  // ESPECIFICACIONES
                  _seccionTitulo('Especificaciones', Icons.cake_rounded),
                  const SizedBox(height: 10),
                  _tarjeta([
                    _filaInfo(
                      Icons.straighten_rounded,
                      'Tamaño',
                      '${p.tamano} personas',
                    ),
                    _divider(),
                    _filaInfo(
                      Icons.layers_rounded,
                      'Relleno',
                      p.relleno.isNotEmpty ? p.relleno : '—',
                    ),
                    _divider(),
                    _filaInfo(
                      Icons.palette_rounded,
                      'Color',
                      p.color.isNotEmpty ? p.color : '—',
                    ),
                    _divider(),
                    _filaInfo(
                      Icons.text_fields_rounded,
                      'Leyenda',
                      p.leyenda.isNotEmpty ? p.leyenda : '—',
                    ),
                    _divider(),
                    _filaInfo(
                      Icons.brush_rounded,
                      'Decoración',
                      p.dibujo.isNotEmpty ? p.dibujo : '—',
                    ),
                    if (p.articulosExtras.isNotEmpty &&
                        p.articulosExtras != 'Ninguno') ...[
                      _divider(),
                      _filaInfo(
                        Icons.add_box_rounded,
                        'Extras',
                        p.articulosExtras,
                      ),
                    ],
                  ]),

                  const SizedBox(height: 20),

                  // MÉTODO DE PAGO
                  _seccionTitulo('Método de pago', Icons.payments_rounded),
                  const SizedBox(height: 10),
                  Row(
                    children: ['Efectivo', 'Transferencia', 'Tarjeta'].map((
                      metodo,
                    ) {
                      final sel = p.metodoPago == metodo;
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.vino
                                : AppColors.superficie,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: sel ? AppColors.vino : AppColors.borde,
                              width: sel ? 2 : 1,
                            ),
                            boxShadow: sel
                                ? [
                                    BoxShadow(
                                      color: AppColors.vino.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Column(
                            children: [
                              Icon(
                                metodo == 'Efectivo'
                                    ? Icons.payments_rounded
                                    : metodo == 'Transferencia'
                                    ? Icons.account_balance_rounded
                                    : Icons.credit_card_rounded,
                                color: sel
                                    ? AppColors.textoSobreVino
                                    : AppColors.borde,
                                size: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                metodo,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: sel
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: sel
                                      ? AppColors.textoSobreVino
                                      : AppColors.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // RESUMEN DE PAGO
                  _seccionTitulo('Resumen de pago', Icons.receipt_long_rounded),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.superficie,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borde),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.negro.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _filaPago(
                          'Costo del pastel',
                          '\$${precioPastel.toStringAsFixed(2)}',
                          Icons.cake_rounded,
                          AppColors.textoPrimario,
                        ),
                        if (p.flete > 0) ...[
                          _divider(),
                          _filaPago(
                            'Flete (domicilio)',
                            '\$${p.flete.toStringAsFixed(2)}',
                            Icons.local_shipping_rounded,
                            Colors.blue,
                          ),
                        ],
                        if (p.importeBase > 0) ...[
                          _divider(),
                          _filaPago(
                            'Depósito por base',
                            '\$${p.importeBase.toStringAsFixed(2)}',
                            Icons.inventory_2_rounded,
                            Colors.brown,
                          ),
                        ],
                        _divider(),
                        _filaPago(
                          'Total del pedido',
                          '\$${p.total.toStringAsFixed(2)}',
                          Icons.calculate_rounded,
                          Colors.black87,
                          bold: true,
                        ),
                        _divider(),
                        _filaPago(
                          'Anticipo recibido',
                          '− \$${p.anticipo.toStringAsFixed(2)}',
                          Icons.south_rounded,
                          AppColors.listo,
                        ),
                        const SizedBox(height: 4),

                        // ── CORRECCIÓN 1: usar restoActual
                        // recalculado, no p.resto ──
                        Container(
                          margin: const EdgeInsets.all(12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.vino, AppColors.cereza],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SALDO PENDIENTE',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  Text(
                                    'Por cobrar al entregar',
                                    style: TextStyle(
                                      color: Colors.white38,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                              // Muestra el recálculo en tiempo real
                              Text(
                                '\$${restoActual.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.textoSobreVino,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String valor,
    IconData icono,
    String texto,
    Color color,
  ) {
    return PopupMenuItem(
      value: valor,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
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
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.seleccionado,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icono, color: AppColors.oroTexto, size: 16),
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
        const SizedBox(width: 10),
        Expanded(
          child: Divider(
            color: AppColors.borde.withValues(alpha: 0.6),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _tarjeta(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _filaInfo(IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.seleccionado.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: AppColors.oroTexto, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textoSecundario,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaPago(
    String label,
    String valor,
    IconData icono,
    Color color, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: color, size: 15),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: bold ? 14 : 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: AppColors.textoSecundario,
              ),
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: bold ? 16 : 14,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
    color: AppColors.borde.withValues(alpha: 0.4),
    height: 1,
    indent: 16,
    endIndent: 16,
  );
}

class PantallaFotoCompleta extends StatelessWidget {
  final String rutaImagen;
  const PantallaFotoCompleta({super.key, required this.rutaImagen});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.negro,
    appBar: AppBar(
      backgroundColor: AppColors.negro,
      foregroundColor: AppColors.textoSobreVino,
      elevation: 0,
    ),
    body: Center(
      child: Hero(
        tag: rutaImagen,
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 4,
          child: Image.file(File(rutaImagen)),
        ),
      ),
    ),
  );
}
