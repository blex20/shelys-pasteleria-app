import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'pedido.dart';
import 'pedido_repository.dart';
import 'notification_helper.dart';
import 'pdf_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme/app_colors.dart';

class NuevoPedidoPage extends StatefulWidget {
  final Pedido? pedidoParaEditar;
  const NuevoPedidoPage({super.key, this.pedidoParaEditar});

  @override
  State<NuevoPedidoPage> createState() => _NuevoPedidoPageState();
}

class _NuevoPedidoPageState extends State<NuevoPedidoPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _cliente = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _flete = TextEditingController();
  final _tamano = TextEditingController();
  final _relleno = TextEditingController();
  final _color = TextEditingController();
  final _leyenda = TextEditingController();
  final _dibujo = TextEditingController();
  final _articulosExtras = TextEditingController();
  final _importeBase = TextEditingController();
  final _precioPastel = TextEditingController();
  final _anticipo = TextEditingController();

  DateTime _fechaEntrega = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _horaEntrega = const TimeOfDay(hour: 12, minute: 0);
  bool _entregaDomicilio = false;
  bool _requiereBase = false;
  String _metodoPago = 'Efectivo';

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  bool get _esModoEdicion => widget.pedidoParaEditar != null;

  double get _precioPastelVal => double.tryParse(_precioPastel.text) ?? 0.0;
  double get _fleteVal =>
      _entregaDomicilio ? (double.tryParse(_flete.text) ?? 0.0) : 0.0;
  double get _importeBaseVal =>
      _requiereBase ? (double.tryParse(_importeBase.text) ?? 0.0) : 0.0;
  double get _anticipoVal => double.tryParse(_anticipo.text) ?? 0.0;
  double get _totalReal => _precioPastelVal + _fleteVal + _importeBaseVal;
  double get _saldo => _totalReal - _anticipoVal;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    if (_esModoEdicion) {
      final p = widget.pedidoParaEditar!;
      _cliente.text = p.cliente == '(Borrador sin nombre)' ? '' : p.cliente;
      _telefono.text = p.telefono;
      _entregaDomicilio = p.entregaDomicilio;
      _direccion.text = p.direccion ?? '';
      _flete.text = p.flete > 0 ? p.flete.toString() : '';
      _tamano.text = p.tamano;
      _relleno.text = p.relleno;
      _color.text = p.color;
      _leyenda.text = p.leyenda;
      _dibujo.text = p.dibujo;
      _articulosExtras.text = p.articulosExtras;
      _requiereBase = p.requiereBase;
      _importeBase.text = p.importeBase > 0 ? p.importeBase.toString() : '';
      final soloP = p.total - p.flete - p.importeBase;
      _precioPastel.text = soloP > 0 ? soloP.toStringAsFixed(2) : '';
      _anticipo.text = p.anticipo > 0 ? p.anticipo.toString() : '';
      _fechaEntrega = p.fechaEntrega;
      _horaEntrega = TimeOfDay.fromDateTime(p.fechaEntrega);
      _metodoPago = p.metodoPago;
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _cliente.dispose();
    _telefono.dispose();
    _direccion.dispose();
    _flete.dispose();
    _tamano.dispose();
    _relleno.dispose();
    _color.dispose();
    _leyenda.dispose();
    _dibujo.dispose();
    _articulosExtras.dispose();
    _importeBase.dispose();
    _precioPastel.dispose();
    _anticipo.dispose();
    super.dispose();
  }

  void _mostrarAlerta(String mensaje, IconData icono, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icono, color: Colors.white),
            const SizedBox(width: 12),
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

  Future<void> _manejarCierreInesperado() async {
    final tieneDatos =
        _cliente.text.isNotEmpty ||
        _telefono.text.isNotEmpty ||
        _tamano.text.isNotEmpty ||
        _leyenda.text.isNotEmpty;
    if (!tieneDatos) {
      Navigator.pop(context, false);
      return;
    }

    final entregaFinal = DateTime(
      _fechaEntrega.year,
      _fechaEntrega.month,
      _fechaEntrega.day,
      _horaEntrega.hour,
      _horaEntrega.minute,
    );

    if (!_esModoEdicion ||
        (_esModoEdicion && widget.pedidoParaEditar!.isBorrador)) {
      if (_esModoEdicion) {
        final p = widget.pedidoParaEditar!;
        p.cliente = _cliente.text.isEmpty
            ? '(Borrador sin nombre)'
            : _cliente.text;
        p.telefono = _telefono.text;
        p.entregaDomicilio = _entregaDomicilio;
        p.direccion = _direccion.text;
        p.flete = _fleteVal;
        p.tamano = _tamano.text;
        p.relleno = _relleno.text;
        p.color = _color.text;
        p.leyenda = _leyenda.text;
        p.requiereBase = _requiereBase;
        p.importeBase = _importeBaseVal;
        p.total = _totalReal;
        p.anticipo = _anticipoVal;
        p.resto = _saldo;
        p.fechaEntrega = entregaFinal;
        p.isBorrador = true;
        p.metodoPago = _metodoPago;
        PedidoRepository.guardarEnTelefono();
        _mostrarAlerta('Borrador actualizado', Icons.save, Colors.grey[300]!);
      }
    } else {
      final nuevo = Pedido(
        cliente: _cliente.text.isEmpty
            ? '(Borrador sin nombre)'
            : _cliente.text,
        telefono: _telefono.text,
        entregaDomicilio: _entregaDomicilio,
        direccion: _direccion.text,
        flete: _fleteVal,
        fechaRegistro: DateTime.now(),
        fechaEntrega: entregaFinal,
        tamano: _tamano.text,
        relleno: _relleno.text,
        color: _color.text,
        leyenda: _leyenda.text,
        dibujo: _dibujo.text,
        requiereBase: _requiereBase,
        importeBase: _importeBaseVal,
        total: _totalReal,
        anticipo: _anticipoVal,
        resto: _saldo,
        articulosExtras: _articulosExtras.text,
        imagenPath: '',
        isBorrador: true,
        metodoPago: _metodoPago,
      );
      final resultado = await PedidoRepository.agregarPedido(nuevo);
      if (resultado == GuardadoResultado.encolado && mounted) {
        _mostrarAlerta(
          'Sin internet — pedido guardado localmente, se sincronizará pronto',
          Icons.cloud_upload_rounded,
          AppColors.pendiente,
        );
      } else {
        _mostrarAlerta(
          'Guardado como borrador',
          Icons.drafts,
          Colors.grey[300]!,
        );
      }
    }
    Navigator.pop(context, true);
  }

  Future<void> _guardarPedido() async {
    if (!_formKey.currentState!.validate()) {
      _mostrarAlerta(
        'Faltan campos obligatorios',
        Icons.warning_amber_rounded,
        AppColors.pendiente,
      );
      return;
    }

    final entregaFinal = DateTime(
      _fechaEntrega.year,
      _fechaEntrega.month,
      _fechaEntrega.day,
      _horaEntrega.hour,
      _horaEntrega.minute,
    );

    late Pedido pedidoGuardado;

    if (_esModoEdicion) {
      final p = widget.pedidoParaEditar!;
      await NotificationHelper.cancelarAvisos(p);
      p.cliente = _cliente.text;
      p.telefono = _telefono.text;
      p.entregaDomicilio = _entregaDomicilio;
      p.direccion = _direccion.text.isEmpty ? 'N/A' : _direccion.text;
      p.flete = _fleteVal;
      p.fechaEntrega = entregaFinal;
      p.tamano = _tamano.text;
      p.relleno = _relleno.text;
      p.color = _color.text;
      p.leyenda = _leyenda.text;
      p.dibujo = _dibujo.text.isEmpty ? 'Sin dibujo' : _dibujo.text;
      p.requiereBase = _requiereBase;
      p.importeBase = _importeBaseVal;
      p.total = _totalReal;
      p.anticipo = _anticipoVal;
      p.resto = _saldo;
      p.articulosExtras = _articulosExtras.text.isEmpty
          ? 'Ninguno'
          : _articulosExtras.text;
      p.isBorrador = false;
      p.metodoPago = _metodoPago;
      PedidoRepository.reordenarSinGuardar();
      await PedidoRepository.guardarEnTelefono(pedidoAfectado: p);
      await NotificationHelper.programarAvisos(p);
      _mostrarAlerta(
        'Pedido editado con éxito',
        Icons.edit,
        const Color(0xFFE3F2FD),
      );
      pedidoGuardado = p;
    } else {
      final nuevo = Pedido(
        cliente: _cliente.text,
        telefono: _telefono.text,
        entregaDomicilio: _entregaDomicilio,
        direccion: _direccion.text,
        flete: _fleteVal,
        fechaRegistro: DateTime.now(),
        fechaEntrega: entregaFinal,
        tamano: _tamano.text,
        relleno: _relleno.text,
        color: _color.text,
        leyenda: _leyenda.text,
        dibujo: _dibujo.text,
        requiereBase: _requiereBase,
        importeBase: _importeBaseVal,
        total: _totalReal,
        anticipo: _anticipoVal,
        resto: _saldo,
        articulosExtras: _articulosExtras.text,
        imagenPath: '',
        isBorrador: false,
        metodoPago: _metodoPago,
      );
      PedidoRepository.agregarPedido(nuevo);
      await NotificationHelper.notificarNuevoPedido(nuevo);
      await NotificationHelper.programarAvisos(nuevo);
      _mostrarAlerta(
        'Pedido guardado',
        Icons.check_circle_outline,
        const Color(0xFFE8F5E9),
      );
      pedidoGuardado = nuevo;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          const Center(child: CircularProgressIndicator(color: AppColors.vino)),
    );

    final linkImagen = await PdfHelper.generarYSubirNotaImagen(pedidoGuardado);
    if (mounted) Navigator.pop(context);

    if (linkImagen == null) {
      if (mounted) {
        _mostrarAlerta('Error al subir imagen', Icons.error, AppColors.error);
        Navigator.pop(context, true);
      }
      return;
    }

    if (pedidoGuardado.telefono.isEmpty) {
      if (mounted) {
        _mostrarAlerta('Sin teléfono para WhatsApp', Icons.info, Colors.blue);
        Navigator.pop(context, true);
      }
      return;
    }

    final mensaje =
        '¡Hola, ${pedidoGuardado.cliente}! 👋🎂\n\n'
        'En Shely\'s Pastelería es un placer preparar algo especial para ti. 🍰✨\n'
        '🧾Aquí tienes el comprobante de tu pedido:\n'
        '$linkImagen\n'
        '¡Sabemos que te va a encantar! 🎂 \n\n'
        '*Shely\'s Pastelería* 🍰';

    String numeroLimpio = pedidoGuardado.telefono.replaceAll(RegExp(r'\D'), '');
    if (numeroLimpio.length == 10) numeroLimpio = '52$numeroLimpio';

    final url = Uri.parse(
      'https://wa.me/$numeroLimpio?text=${Uri.encodeComponent(mensaje)}',
    );

    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('No se pudo abrir WhatsApp: $e');
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _manejarCierreInesperado();
      },
      child: Scaffold(
        backgroundColor: AppColors.fondo,
        body: FadeTransition(
          opacity: _fadeAnim,
          child: Form(
            key: _formKey,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ── HEADER ──────────────────────────
                SliverAppBar(
                  expandedHeight: 110 + topPadding,
                  floating: false,
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  shadowColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  backgroundColor: AppColors.vino,
                  systemOverlayStyle: const SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.light,
                  ),
                  leading: IconButton(
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    onPressed: _manejarCierreInesperado,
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
                        padding: EdgeInsets.fromLTRB(
                          16,
                          topPadding + 50,
                          16,
                          16,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.seleccionado.withValues(
                                  alpha: 0.3,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                              child: const Icon(
                                Icons.dining,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _esModoEdicion
                                      ? 'Editar Pedido'
                                      : 'Nuevo Pedido',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  "Shely's Pastelería",
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    fontSize: 11,
                                    fontStyle: FontStyle.italic,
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

                // ── FORMULARIO ──────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // ── CLIENTE ─────────────────────
                      _seccionTitulo('Datos del Cliente', Icons.person_rounded),
                      const SizedBox(height: 12),
                      _buildInput(
                        'Nombre del cliente',
                        _cliente,
                        Icons.person_rounded,
                      ),
                      _buildInput(
                        'Teléfono',
                        _telefono,
                        Icons.phone_rounded,
                        type: TextInputType.phone,
                      ),
                      _tarjetaSwitch(
                        titulo: '¿Entrega a domicilio?',
                        icono: Icons.local_shipping_rounded,
                        valor: _entregaDomicilio,
                        onChanged: (val) => setState(() {
                          _entregaDomicilio = val;
                          if (!val) _flete.clear();
                        }),
                      ),
                      if (_entregaDomicilio) ...[
                        _buildInput(
                          'Dirección',
                          _direccion,
                          Icons.location_on_rounded,
                        ),
                        _buildInput(
                          'Flete \$',
                          _flete,
                          Icons.local_shipping_rounded,
                          type: TextInputType.number,
                          esOpcional: true,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // ── PASTEL ──────────────────────
                      _seccionTitulo('Especificaciones', Icons.dining),
                      const SizedBox(height: 12),
                      _buildInput(
                        'Tamaño (Personas)',
                        _tamano,
                        Icons.people_rounded,
                        type: TextInputType.number,
                      ),
                      _buildInput('Relleno', _relleno, Icons.layers_rounded),
                      _buildInput('Color', _color, Icons.palette_rounded),
                      _buildInput(
                        'Leyenda / Frase',
                        _leyenda,
                        Icons.text_fields_rounded,
                      ),
                      _buildInput(
                        'Decoración (Opcional)',
                        _dibujo,
                        Icons.brush_rounded,
                        esOpcional: true,
                      ),
                      _buildInput(
                        'Artículos Extras (Opcional)',
                        _articulosExtras,
                        Icons.add_box_rounded,
                        esOpcional: true,
                      ),
                      _tarjetaSwitch(
                        titulo: '¿Requiere Base Especial?',
                        icono: Icons.inventory_2_rounded,
                        valor: _requiereBase,
                        onChanged: (val) => setState(() {
                          _requiereBase = val;
                          if (!val) _importeBase.clear();
                        }),
                      ),
                      if (_requiereBase)
                        _buildInput(
                          'Depósito por base \$',
                          _importeBase,
                          Icons.attach_money_rounded,
                          type: TextInputType.number,
                          esOpcional: true,
                          onChanged: (_) => setState(() {}),
                        ),

                      const SizedBox(height: 8),

                      // ── FECHA ───────────────────────
                      _seccionTitulo(
                        'Fecha y Hora',
                        Icons.calendar_today_rounded,
                      ),
                      const SizedBox(height: 12),
                      _tarjetaFecha(
                        icono: Icons.calendar_today_rounded,
                        titulo: 'Fecha de entrega',
                        subtitulo:
                            '${_fechaEntrega.day}/${_fechaEntrega.month}/${_fechaEntrega.year}',
                        onTap: () async {
                          final p = await showDatePicker(
                            context: context,
                            initialDate: _fechaEntrega,
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2030),
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: AppColors.vino,
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (p != null) setState(() => _fechaEntrega = p);
                        },
                      ),
                      const SizedBox(height: 8),
                      _tarjetaFecha(
                        icono: Icons.access_time_rounded,
                        titulo: 'Hora de entrega',
                        subtitulo: _horaEntrega.format(context),
                        onTap: () async {
                          final p = await showTimePicker(
                            context: context,
                            initialTime: _horaEntrega,
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: AppColors.vino,
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (p != null) setState(() => _horaEntrega = p);
                        },
                      ),

                      const SizedBox(height: 8),

                      // ── COSTOS ──────────────────────
                      _seccionTitulo('Costos', Icons.receipt_long_rounded),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInput(
                              'Precio del pastel \$',
                              _precioPastel,
                              Icons.dining,
                              type: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildInput(
                              'Anticipo \$',
                              _anticipo,
                              Icons.payments_rounded,
                              type: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),

                      // Desglose
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borde),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.negro.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _filaDesglose(
                              'Costo del pastel',
                              '\$${_precioPastelVal.toStringAsFixed(2)}',
                              Icons.dining,
                              AppColors.textoPrimario,
                            ),
                            if (_entregaDomicilio && _fleteVal > 0) ...[
                              Divider(
                                color: AppColors.borde.withValues(alpha: 0.5),
                                height: 1,
                              ),
                              _filaDesglose(
                                'Flete',
                                '+ \$${_fleteVal.toStringAsFixed(2)}',
                                Icons.local_shipping_rounded,
                                Colors.blue,
                              ),
                            ],
                            if (_requiereBase && _importeBaseVal > 0) ...[
                              Divider(
                                color: AppColors.borde.withValues(alpha: 0.5),
                                height: 1,
                              ),
                              _filaDesglose(
                                'Depósito base',
                                '+ \$${_importeBaseVal.toStringAsFixed(2)}',
                                Icons.inventory_2_rounded,
                                Colors.brown,
                              ),
                            ],
                            Divider(color: AppColors.borde, height: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'TOTAL A COBRAR',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                  Text(
                                    '\$${_totalReal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Saldo pendiente
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.vino, AppColors.cereza],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.vino.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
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
                            Text(
                              '\$${_saldo.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── MÉTODO DE PAGO ──────────────
                      _seccionTitulo('Método de Pago', Icons.payments_rounded),
                      const SizedBox(height: 12),
                      Row(
                        children: ['Efectivo', 'Transferencia', 'Tarjeta'].map((
                          metodo,
                        ) {
                          final sel = _metodoPago == metodo;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _metodoPago = metodo),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: sel ? AppColors.vino : Colors.white,
                                  border: Border.all(
                                    color: sel
                                        ? AppColors.vino
                                        : AppColors.borde,
                                    width: sel ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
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
                                          ? Colors.white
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
                                            ? Colors.white
                                            : AppColors.textoSecundario,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 32),

                      // ── BOTÓN GUARDAR ───────────────
                      Container(
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.vino, AppColors.cereza],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.cereza.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _guardarPedido,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _esModoEdicion
                                ? 'GUARDAR CAMBIOS'
                                : 'GUARDAR PEDIDO',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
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
        const SizedBox(width: 8),
        Expanded(
          child: Divider(
            color: AppColors.borde.withValues(alpha: 0.6),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildInput(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType type = TextInputType.text,
    Function(String)? onChanged,
    bool esOpcional = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textoSecundario),
          prefixIcon: Icon(icon, color: AppColors.textoSecundario, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.vino, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.borde),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        validator: (v) =>
            !esOpcional && (v == null || v.isEmpty) ? 'Obligatorio' : null,
      ),
    );
  }

  Widget _tarjetaSwitch({
    required String titulo,
    required IconData icono,
    required bool valor,
    required Function(bool) onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SwitchListTile(
        title: Text(
          titulo,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
            fontSize: 14,
          ),
        ),
        secondary: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.seleccionado.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icono, color: AppColors.oroTexto, size: 18),
        ),
        value: valor,
        activeThumbColor: AppColors.vino,
        activeTrackColor: AppColors.seleccionado,
        onChanged: onChanged,
      ),
    );
  }

  Widget _tarjetaFecha({
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borde),
          boxShadow: [
            BoxShadow(
              color: AppColors.negro.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.seleccionado.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: AppColors.oroTexto, size: 18),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textoSecundario,
                  ),
                ),
                Text(
                  subtitulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: AppColors.textoSecundario,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaDesglose(
    String label,
    String valor,
    IconData icono,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: color, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 13, color: color)),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
