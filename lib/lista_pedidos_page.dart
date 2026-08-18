import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'pedido_repository.dart';
import 'pedido.dart';
import 'nuevo_pedido_page.dart';
import 'detalle_pedido_page.dart';
import 'firestore_service.dart';
import 'theme/app_colors.dart';
import 'widgets/shelys_header.dart';

class ListaPedidosPage extends StatefulWidget {
  const ListaPedidosPage({super.key});
  @override
  State<ListaPedidosPage> createState() => _ListaPedidosPageState();
}

class _ListaPedidosPageState extends State<ListaPedidosPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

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

  String _obtenerTextoFecha(DateTime fecha) {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final manana = hoy.add(const Duration(days: 1));
    final d = DateTime(fecha.year, fecha.month, fecha.day);
    String base = DateFormat("EEEE, d 'de' MMMM", 'es_ES').format(fecha);
    base = base[0].toUpperCase() + base.substring(1);
    if (d == hoy) return 'HOY — $base';
    if (d == manana) return 'MAÑANA — $base';
    return base.toUpperCase();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: StreamBuilder<List<Pedido>>(
        stream: FirestoreService.streamPedidos(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _pantallaError();
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return _pantallaCargando();
          }
          if (snapshot.hasData) {
            PedidoRepository.actualizarDesdeFirestore(snapshot.data!);
          }

          final lista = PedidoRepository.pedidosActivos;
          final pendientes = lista
              .where((p) => !p.isRealizado && !p.isEntregado && !p.isCancelado)
              .length;
          final listos = lista
              .where((p) => p.isRealizado && !p.isEntregado)
              .length;
          final entregados = lista.where((p) => p.isEntregado).length;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── HEADER ──────────────────────────────
              SliverToBoxAdapter(
                child: ShelysHeader(
                  pendientes: pendientes,
                  listos: listos,
                  entregados: entregados,
                  onBuscar: () => showSearch(
                    context: context,
                    delegate: PedidoSearchDelegate(
                      PedidoRepository.pedidosActivos,
                    ),
                  ),
                ),
              ),
              // Las píldoras de ShelysHeader sobresalen 22px hacia abajo
              // (Positioned bottom: -22) — dejamos ese espacio libre para
              // que no queden encimadas con el contenido que sigue.
              const SliverToBoxAdapter(child: SizedBox(height: 22)),

              // ── LISTA ────────────────────────────────
              if (lista.isEmpty)
                SliverFillRemaining(child: _pantallaVacia())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final pedido = lista[index];
                      final mostrarEncabezado =
                          index == 0 ||
                          pedido.fechaEntrega.day !=
                              lista[index - 1].fechaEntrega.day ||
                          pedido.fechaEntrega.month !=
                              lista[index - 1].fechaEntrega.month;

                      final anim = Tween<double>(begin: 0, end: 1).animate(
                        CurvedAnimation(
                          parent: _animController,
                          curve: Interval(
                            (index * 0.08).clamp(0.0, 0.8),
                            1.0,
                            curve: Curves.easeOut,
                          ),
                        ),
                      );

                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.2),
                            end: Offset.zero,
                          ).animate(anim),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (mostrarEncabezado)
                                _encabezadoFecha(pedido.fechaEntrega),
                              _TarjetaPedido(
                                key: ValueKey(
                                  pedido.firestoreId ??
                                      pedido.fechaRegistro.toString(),
                                ),
                                pedido: pedido,
                                onChanged: () => setState(() {}),
                                onGlobo: _mostrarGlobo,
                              ),
                            ],
                          ),
                        ),
                      );
                    }, childCount: lista.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _encabezadoFecha(DateTime fecha) {
    final texto = _obtenerTextoFecha(fecha);
    final esHoy = texto.startsWith('HOY');
    final esManana = texto.startsWith('MAÑANA');
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8, left: 2),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: esHoy
                  ? AppColors.vino
                  : esManana
                  ? AppColors.oro
                  : AppColors.borde,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                // El pill de "hoy" es vino oscuro -> texto claro.
                // El de "mañana" es oro brillante -> el oro NO tiene
                // contraste suficiente con blanco, usamos texto oscuro.
                color: esHoy ? AppColors.textoSobreVino : AppColors.textoPrimario,
                letterSpacing: 0.8,
              ),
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
      ),
    );
  }

  Widget _pantallaCargando() => Scaffold(
    backgroundColor: AppColors.fondo,
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.vino),
          const SizedBox(height: 16),
          Text(
            'Cargando pedidos...',
            style: TextStyle(color: AppColors.textoSecundario, fontSize: 14),
          ),
        ],
      ),
    ),
  );

  Widget _pantallaError() => Scaffold(
    backgroundColor: AppColors.fondo,
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Sin conexión',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textoPrimario,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Revisa tu conexión a internet',
            style: TextStyle(color: AppColors.textoSecundario, fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget _pantallaVacia() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: const BoxDecoration(
            color: AppColors.seleccionado,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.cake_outlined,
            size: 46,
            color: AppColors.oroTexto,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Sin pedidos por ahora',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Toca + para agregar uno nuevo',
          style: TextStyle(
            color: AppColors.textoSecundario.withValues(alpha: 0.8),
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

// ── TARJETA DE PEDIDO ────────────────────────────
class _TarjetaPedido extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback onChanged;
  final Function(String, IconData, Color) onGlobo;

  const _TarjetaPedido({
    super.key,
    required this.pedido,
    required this.onChanged,
    required this.onGlobo,
  });

  Color _colorAvatar(String nombre) {
    if (nombre.isEmpty) return AppColors.seleccionado;
    final colores = [
      const Color(0xFFFDE8EE),
      const Color(0xFFE8F5E9),
      const Color(0xFFE3F2FD),
      const Color(0xFFFFF8E1),
      const Color(0xFFF3E5F5),
      const Color(0xFFE0F7FA),
    ];
    return colores[nombre.codeUnitAt(0) % colores.length];
  }

  Color _colorTextoAvatar(String nombre) {
    if (nombre.isEmpty) return AppColors.textoPrimario;
    final colores = [
      AppColors.textoPrimario,
      const Color(0xFF2E7D32),
      const Color(0xFF1565C0),
      const Color(0xFFE65100),
      const Color(0xFF6A1B9A),
      const Color(0xFF00695C),
    ];
    return colores[nombre.codeUnitAt(0) % colores.length];
  }

  @override
  Widget build(BuildContext context) {
    Color cardColor = AppColors.superficie;
    Color borderColor = AppColors.superficieCrema;
    if (pedido.isEntregado) {
      cardColor = AppColors.superficieCrema;
      borderColor = AppColors.borde;
    } else if (pedido.isRealizado) {
      cardColor = const Color(0xFFE8F5E9);
      borderColor = AppColors.listo.withValues(alpha: 0.25);
    } else if (pedido.isCancelado) {
      cardColor = const Color(0xFFFFF8E1);
      borderColor = AppColors.pendiente.withValues(alpha: 0.2);
    }

    final inicial = pedido.cliente.isNotEmpty
        ? pedido.cliente[0].toUpperCase()
        : '?';

    return Dismissible(
      key: ObjectKey(pedido.firestoreId ?? pedido.fechaRegistro.toString()),
      background: _fondoDesliz(
        AppColors.entregado,
        Alignment.centerLeft,
        Icons.check_circle_outline_rounded,
        'Entregado',
      ),
      secondaryBackground: _fondoDesliz(
        AppColors.listo,
        Alignment.centerRight,
        pedido.isRealizado ? Icons.remove_done : Icons.done_all_rounded,
        pedido.isRealizado ? 'Desmarcar' : 'Realizado',
      ),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          pedido.isEntregado = !pedido.isEntregado;
          onGlobo(
            pedido.isEntregado ? 'Marcado como ENTREGADO' : 'Marca quitada',
            Icons.check_circle_rounded,
            AppColors.entregado,
          );
        } else {
          pedido.isRealizado = !pedido.isRealizado;
          onGlobo(
            pedido.isRealizado ? 'Marcado como REALIZADO' : 'Marca quitada',
            Icons.done_all_rounded,
            AppColors.listo,
          );
        }
        await PedidoRepository.guardarEnTelefono(pedidoAfectado: pedido);
        onChanged();
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.negro.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              if (pedido.isBorrador) {
                await Navigator.push(
                  context,
                  _rutaAnimada(NuevoPedidoPage(pedidoParaEditar: pedido)),
                );
              } else {
                await Navigator.push(
                  context,
                  _rutaAnimada(DetallePedidoPage(pedido: pedido)),
                );
              }
              onChanged();
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Avatar con inicial
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _colorAvatar(pedido.cliente),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        inicial,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _colorTextoAvatar(pedido.cliente),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nombre + badge
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                pedido.cliente,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textoPrimario,
                                  decoration: pedido.isCancelado
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (pedido.isBorrador)
                              _badge(
                                'BORRADOR',
                                AppColors.superficieCrema,
                                AppColors.textoPrimario,
                              ),
                            if (pedido.isRealizado &&
                                !pedido.isBorrador &&
                                !pedido.isEntregado)
                              _badge(
                                '✓ LISTO',
                                AppColors.listo.withValues(alpha: 0.12),
                                AppColors.listo,
                              ),
                            if (pedido.isEntregado)
                              _badge(
                                '✓ ENTREGADO',
                                AppColors.entregado.withValues(alpha: 0.12),
                                AppColors.entregado,
                              ),
                            if (pedido.isCancelado)
                              _badge(
                                'CANCELADO',
                                AppColors.error.withValues(alpha: 0.1),
                                AppColors.error,
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),

                        // Hora + personas
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 13,
                              color: AppColors.textoSecundario,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              DateFormat('hh:mm a').format(pedido.fechaEntrega),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textoPrimario,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.people_outline_rounded,
                              size: 13,
                              color: AppColors.textoSecundario,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${pedido.tamano} pax',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textoPrimario,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),

                        // Relleno
                        if (pedido.relleno.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.layers_outlined,
                                size: 13,
                                color: AppColors.borde,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  pedido.relleno,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textoSecundario,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Alerta base
                        if (pedido.importeBase > 0 &&
                            pedido.isEntregado &&
                            !pedido.baseDevuelta) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              '⚠ DEVOLVER BASE: \$${pedido.importeBase.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Derecha: domicilio + chevron
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (pedido.entregaDomicilio)
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.seleccionado,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: AppColors.textoPrimario,
                            size: 13,
                          ),
                        ),
                      if (pedido.entregaDomicilio) const SizedBox(height: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.borde,
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fondoDesliz(
    Color color,
    Alignment align,
    IconData icono,
    String label,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: align,
      padding: EdgeInsets.only(
        left: align == Alignment.centerLeft ? 24 : 0,
        right: align == Alignment.centerRight ? 24 : 0,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: AppColors.textoSobreVino, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textoSobreVino,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String texto, Color fondo, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: textColor,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ── RUTA ANIMADA ─────────────────────────────────
Route _rutaAnimada(Widget pagina) {
  return PageRouteBuilder(
    pageBuilder: (_, animation, _) => pagina,
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    ),
    transitionDuration: const Duration(milliseconds: 280),
  );
}

// ── BUSCADOR ─────────────────────────────────────
class PedidoSearchDelegate extends SearchDelegate {
  final List<Pedido> listaCompleta;
  PedidoSearchDelegate(this.listaCompleta);

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.vino,
        foregroundColor: AppColors.textoSobreVino,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(
          color: AppColors.textoSobreVino.withValues(alpha: 0.4),
        ),
        border: InputBorder.none,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(
      icon: const Icon(Icons.clear, color: AppColors.textoSobreVino),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    icon: const Icon(
      Icons.arrow_back_rounded,
      color: AppColors.textoSobreVino,
    ),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _buscar(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buscar(context);

  Widget _buscar(BuildContext context) {
    final resultados = listaCompleta
        .where((p) => p.cliente.toLowerCase().contains(query.toLowerCase()))
        .toList();

    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_rounded, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Busca por nombre del cliente',
              style: TextStyle(color: Colors.grey[400], fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (resultados.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Sin resultados para "$query"',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: resultados.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final p = resultados[i];
        final inicial = p.cliente.isNotEmpty ? p.cliente[0].toUpperCase() : '?';
        return Container(
          decoration: BoxDecoration(
            color: AppColors.superficie,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            leading: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.seleccionado,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Center(
                child: Text(
                  inicial,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                  ),
                ),
              ),
            ),
            title: Text(
              p.cliente,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textoPrimario,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              DateFormat('dd/MM/yyyy  hh:mm a').format(p.fechaEntrega),
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textoSecundario,
            ),
            onTap: () => Navigator.push(
              context,
              _rutaAnimada(DetallePedidoPage(pedido: p)),
            ),
          ),
        );
      },
    );
  }
}
