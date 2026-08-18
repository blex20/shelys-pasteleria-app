import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'pedido_repository.dart';
import 'pedido.dart';
import 'detalle_pedido_page.dart';
import 'lista_pedidos_page.dart';
import 'ajustes_page.dart';
import 'firestore_service.dart';
import 'theme/app_colors.dart';

class ListaArchivosPage extends StatefulWidget {
  const ListaArchivosPage({super.key});

  @override
  State<ListaArchivosPage> createState() => _ListaArchivosPageState();
}

class _ListaArchivosPageState extends State<ListaArchivosPage> {
  void _mostrarGlobo(String mensaje, IconData icono, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icono, color: Colors.white),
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
    final topPadding = MediaQuery.of(context).padding.top;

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

          final lista = PedidoRepository.pedidosArchivados;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── HEADER ───────────────────────────
              SliverAppBar(
                expandedHeight: 110 + topPadding,
                floating: true,
                snap: true,
                pinned: false,
                elevation: 0,
                scrolledUnderElevation: 0,
                shadowColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                backgroundColor: Colors.transparent,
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
                      padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 14),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.center, // ← clave
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              _rutaAnimada(const AjustesPage()),
                            ),
                            child: Image.asset(
                              'assets/logo.png',
                              width: 70, // ← más grande
                              height: 56, // ← más grande
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment:
                                MainAxisAlignment.center, // ← centrado
                            children: [
                              const Text(
                                'Archivo',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                              Text(
                                'Pedidos entregados',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // Botón búsqueda (quitamos el de ajustes duplicado)
                          GestureDetector(
                            onTap: () => showSearch(
                              context: context,
                              delegate: PedidoSearchDelegate(lista),
                            ),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.search_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── LISTA VACÍA ──────────────────────
              if (lista.isEmpty)
                SliverFillRemaining(child: _pantallaVacia())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final pedido = lista[index];

                      return Dismissible(
                        key: ObjectKey(
                          pedido.firestoreId ?? pedido.fechaRegistro.toString(),
                        ),
                        direction: DismissDirection.endToStart,
                        background: Container(color: Colors.transparent),
                        secondaryBackground: Container(
                          decoration: BoxDecoration(
                            color: AppColors.entregado,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.unarchive_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Desarchivar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        onDismissed: (direction) async {
                          pedido.isArchivado = false;
                          await PedidoRepository.guardarEnTelefono(
                            pedidoAfectado: pedido,
                          );
                          _mostrarGlobo(
                            'Devuelto a Pendientes',
                            Icons.unarchive_rounded,
                            AppColors.entregado,
                          );
                          setState(() {});
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.superficieCrema,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.borde.withValues(alpha: 0.5),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.negro.withValues(alpha: 0.04),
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
                                await Navigator.push(
                                  context,
                                  _rutaAnimada(
                                    DetallePedidoPage(pedido: pedido),
                                  ),
                                );
                                setState(() {});
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    // Avatar gris (archivado)
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: _colorInicial(
                                          pedido.cliente,
                                        ).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: Text(
                                          pedido.cliente.isNotEmpty
                                              ? pedido.cliente[0].toUpperCase()
                                              : '?',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: _colorInicial(
                                              pedido.cliente,
                                            ).withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            pedido.cliente,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today_rounded,
                                                size: 12,
                                                color: Colors.grey,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Entregado el ${DateFormat('dd/MM/yyyy').format(pedido.fechaEntrega)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (pedido.relleno.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              pedido.relleno,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.inventory_2_rounded,
                                      color: AppColors.textoSecundario.withValues(alpha: 0.5),
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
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

  Color _colorInicial(String nombre) {
    const colores = [
      AppColors.textoPrimario,
      AppColors.cereza,
      AppColors.oroTexto,
      AppColors.listo,
      Color(0xFF1565C0),
      Color(0xFFAD1457),
    ];
    if (nombre.isEmpty) return colores[0];
    return colores[nombre.codeUnitAt(0) % colores.length];
  }

  Widget _pantallaCargando() => const Scaffold(
    backgroundColor: AppColors.fondo,
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.vino),
          SizedBox(height: 16),
          Text(
            'Cargando archivo...',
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
          const Text(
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
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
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
          decoration: BoxDecoration(
            color: AppColors.borde.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            size: 44,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Sin pedidos archivados',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Los pedidos entregados aparecerán aquí',
          style: TextStyle(
            color: AppColors.textoSecundario.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

// ── RUTA CON ANIMACIÓN ───────────────────────────
Route _rutaAnimada(Widget pagina) {
  return PageRouteBuilder(
    pageBuilder: (_, animation, _) => pagina,
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    ),
    transitionDuration: const Duration(milliseconds: 300),
  );
}
