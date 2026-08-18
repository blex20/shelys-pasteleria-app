import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'sync_service.dart';
import 'offline_queue.dart';
import 'theme/app_colors.dart';

class ConnectionBanner extends StatefulWidget {
  final Widget child;
  const ConnectionBanner({super.key, required this.child});

  @override
  State<ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<ConnectionBanner> {
  bool _offline = false;
  int _pendientes = 0;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _verificar();
    _sub = Connectivity().onConnectivityChanged.listen((_) => _verificar());
  }

  Future<void> _verificar() async {
    final conectado = await SyncService.hayConexion();
    final pendientes = await OfflineQueue.obtenerTodos();
    if (mounted) {
      setState(() {
        _offline = !conectado;
        _pendientes = pendientes.length;
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Column(
      children: [
        if (_offline)
          Material(
            color: Colors.transparent,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: topPadding + 4,
                bottom: 8,
                left: 16,
                right: 16,
              ),
              color: AppColors.error,
              child: Row(
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pendientes > 0
                          ? 'Sin internet — $_pendientes pedido(s) pendientes de sincronizar'
                          : 'Sin internet — los cambios se guardarán cuando regrese la conexión',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (!_offline && _pendientes > 0)
          Material(
            color: Colors.transparent,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: topPadding + 4,
                bottom: 8,
                left: 16,
                right: 16,
              ),
              color: AppColors.pendiente,
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Sincronizando $_pendientes pedido(s)...',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
