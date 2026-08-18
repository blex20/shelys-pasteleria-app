import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'lista_pedidos_page.dart';
import 'nuevo_pedido_page.dart';
import 'lista_archivos_page.dart';
import 'lista_alertas_page.dart';
import 'perfil_page.dart';
import 'auth_service.dart';
import 'connection_banner.dart';
import 'pedido_repository.dart';
import 'vitrina_repository.dart';
import 'theme/app_colors.dart';
import 'widgets/fab_oro.dart';

class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({super.key});

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

class _PaginaPrincipalState extends State<PaginaPrincipal> {
  int _indiceActual = 0;
  bool _cargandoDatos = true;

  List<Widget> get _pantallas => const [
    ListaPedidosPage(),
    ListaArchivosPage(),
    ListaAlertasPage(),
    PerfilPage(),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: AppColors.vino,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _cargarDatosIniciales();
  }

  Future<void> _cargarDatosIniciales() async {
    try {
      await PedidoRepository.cargarPedidos();
      await VitrinaRepository.cargar();
    } catch (e) {
      print("Error cargando datos iniciales: $e");
    } finally {
      if (mounted) {
        setState(() {
          _cargandoDatos = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AuthService.usuarioActual;
    final esAdmin = usuario?.esAdmin ?? false;

    // Mostramos un indicador elegante mientras descarga los datos iniciales
    if (_cargandoDatos) {
      return const Scaffold(
        backgroundColor: AppColors.fondo,
        body: Center(child: CircularProgressIndicator(color: AppColors.vino)),
      );
    }

    return ConnectionBanner(
      child: Scaffold(
        backgroundColor: AppColors.fondo,
        body: IndexedStack(index: _indiceActual, children: _pantallas),

        // ── FAB circular flotante ──────────────
        floatingActionButton: FabOro(
          onTap: () async {
            await Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, animation, __) => const NuevoPedidoPage(),
                transitionsBuilder: (_, animation, __, child) =>
                    FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position:
                            Tween<Offset>(
                              begin: const Offset(0, 0.04),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOut,
                              ),
                            ),
                        child: child,
                      ),
                    ),
                transitionDuration: const Duration(milliseconds: 280),
              ),
            );
            setState(() {});
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        // ── Barra de navegación ────────────────
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.superficieCrema,
            boxShadow: [
              BoxShadow(
                color: AppColors.negro.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: BottomAppBar(
            shape: const CircularNotchedRectangle(),
            notchMargin: 10,
            color: AppColors.superficieCrema,
            elevation: 0,
            child: SizedBox(
              height: 64,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _botonNav(Icons.list_alt_rounded, 'Pedidos', 0),
                  _botonNav(Icons.folder_rounded, 'Archivos', 1),
                  const SizedBox(width: 60), // hueco del FAB
                  _botonNav(Icons.notifications_rounded, 'Alertas', 2),
                  if (esAdmin)
                    _botonNav(Icons.bar_chart_rounded, 'Stats', 3)
                  else
                    const SizedBox(width: 60),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _botonNav(IconData icono, String etiqueta, int indice) {
    final sel = _indiceActual == indice;
    final color = sel ? AppColors.cereza : AppColors.oroTexto;
    return InkWell(
      onTap: () => setState(() => _indiceActual = indice),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? AppColors.seleccionado : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, color: color, size: sel ? 24 : 22),
            const SizedBox(height: 2),
            Text(
              etiqueta,
              style: TextStyle(
                fontSize: 10,
                fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
