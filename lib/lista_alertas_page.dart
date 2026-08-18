import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'pedido_repository.dart';
import 'pedido.dart';
import 'detalle_pedido_page.dart';
import 'theme/app_colors.dart';

class Alerta {
  final Pedido pedido;
  final String titulo;
  final String mensaje;
  final Color colorBorde;
  final Color colorFondo;
  final IconData icono;
  final int prioridad; // 0=urgente, 1=hoy, 2=mañana, 3=base

  Alerta({
    required this.pedido,
    required this.titulo,
    required this.mensaje,
    required this.colorBorde,
    required this.colorFondo,
    required this.icono,
    required this.prioridad,
  });
}

class ListaAlertasPage extends StatefulWidget {
  const ListaAlertasPage({super.key});

  @override
  State<ListaAlertasPage> createState() => _ListaAlertasPageState();
}

class _ListaAlertasPageState extends State<ListaAlertasPage> {
  List<Alerta> get _generarAlertas {
    final hoy = DateTime.now();
    final manana = hoy.add(const Duration(days: 1));
    final alertas = <Alerta>[];

    for (final p in PedidoRepository.pedidosActivos) {
      if (p.isCancelado || p.isBorrador) continue;

      // Base no devuelta (≥3 días)
      if (p.requiereBase && p.isEntregado && !p.baseDevuelta) {
        final dias = hoy.difference(p.fechaEntrega).inDays;
        if (dias >= 3) {
          alertas.add(
            Alerta(
              pedido: p,
              titulo: 'Base Pendiente',
              mensaje:
                  'Han pasado $dias días — Cobrar: \$${p.importeBase.toStringAsFixed(2)}',
              colorBorde: AppColors.oroTexto,
              colorFondo: AppColors.seleccionado,
              icono: Icons.inventory_2_rounded,
              prioridad: 3,
            ),
          );
          continue;
        }
      }

      if (!p.isRealizado && !p.isEntregado) {
        final esHoy =
            p.fechaEntrega.year == hoy.year &&
            p.fechaEntrega.month == hoy.month &&
            p.fechaEntrega.day == hoy.day;
        final esManana =
            p.fechaEntrega.year == manana.year &&
            p.fechaEntrega.month == manana.month &&
            p.fechaEntrega.day == manana.day;

        if (esHoy) {
          final mins = p.fechaEntrega.difference(hoy).inMinutes;
          if (mins <= 60) {
            final textoMins = mins < 0
                ? 'Atrasado ${mins.abs()} min'
                : 'En $mins min';
            alertas.add(
              Alerta(
                pedido: p,
                titulo: '¡URGENTE!',
                mensaje: textoMins,
                colorBorde: AppColors.error,
                colorFondo: AppColors.error.withValues(alpha: 0.08),
                icono: Icons.warning_amber_rounded,
                prioridad: 0,
              ),
            );
          } else {
            alertas.add(
              Alerta(
                pedido: p,
                titulo: 'Entrega Hoy',
                mensaje: 'Pendiente de realizar',
                colorBorde: AppColors.pendiente,
                colorFondo: AppColors.pendiente.withValues(alpha: 0.08),
                icono: Icons.schedule_rounded,
                prioridad: 1,
              ),
            );
          }
        } else if (esManana && hoy.hour >= 19) {
          alertas.add(
            Alerta(
              pedido: p,
              titulo: 'Para Mañana',
              mensaje: 'Preparar desde hoy',
              colorBorde: AppColors.textoPrimario,
              colorFondo: AppColors.superficieCrema,
              icono: Icons.calendar_today_rounded,
              prioridad: 2,
            ),
          );
        }
      }
    }

    alertas.sort((a, b) {
      if (a.prioridad != b.prioridad) return a.prioridad.compareTo(b.prioridad);
      return a.pedido.fechaEntrega.compareTo(b.pedido.fechaEntrega);
    });
    return alertas;
  }

  @override
  Widget build(BuildContext context) {
    final alertas = _generarAlertas;
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── HEADER ───────────────────────────────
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
                    crossAxisAlignment: CrossAxisAlignment.center, // ← clave
                    children: [
                      // Logo — sin GestureDetector, solo visual
                      Image.asset(
                        'assets/logo.png',
                        width: 80, // ← más grande
                        height: 56, // ← más grande
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 12),
                      // Título alineado al centro del logo
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment:
                            MainAxisAlignment.center, // ← centrado
                        children: [
                          const Text(
                            'Alertas',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            'Central de avisos',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Badge con conteo
                      if (alertas.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications_active_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${alertas.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── CONTENIDO ──────────────────────────
          if (alertas.isEmpty)
            SliverFillRemaining(child: _pantallaVacia())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _tarjetaAlerta(alertas[index]),
                  childCount: alertas.length,
                ),
              ),
            ),
        ],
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

  Widget _tarjetaAlerta(Alerta alerta) {
    final p = alerta.pedido;
    // Color de borde más suave para el contenedor
    final borderColor = alerta.colorBorde.withValues(alpha: 0.4);
    final bgColor = alerta.colorFondo;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, animation, _) => DetallePedidoPage(pedido: p),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 250),
          ),
        );
        setState(() {});
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: alerta.colorBorde.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar del cliente
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: (p.imagenPath?.isNotEmpty ?? false)
                    ? Image.file(
                        File(p.imagenPath!),
                        width: 62,
                        height: 62,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: _colorInicial(
                            p.cliente,
                          ).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            p.cliente.isNotEmpty
                                ? p.cliente[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: _colorInicial(p.cliente),
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),

              // Info principal
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.cliente,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: alerta.colorBorde.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alerta.mensaje,
                      style: TextStyle(
                        color: alerta.colorBorde,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 12,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 3),
                        Text(
                          DateFormat('hh:mm a').format(p.fechaEntrega),
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          Icons.people_outline_rounded,
                          size: 12,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${p.tamano} pax',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Badge derecho
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                decoration: BoxDecoration(
                  color: alerta.colorBorde.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(alerta.icono, color: alerta.colorBorde, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      alerta.titulo,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: alerta.colorBorde,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pantallaVacia() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: AppColors.listo.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_circle_outline_rounded,
            size: 46,
            color: AppColors.listo,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          '¡Todo bajo control!',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'No hay alertas urgentes por ahora',
          style: TextStyle(
            color: AppColors.textoSecundario.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}
