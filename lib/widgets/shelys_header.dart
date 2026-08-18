import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ShelysHeader extends StatelessWidget {
  final int pendientes;
  final int listos;
  final int entregados;
  final VoidCallback? onBuscar;

  const ShelysHeader({
    super.key,
    required this.pendientes,
    required this.listos,
    required this.entregados,
    this.onBuscar,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(gradient: AppColors.gradienteVino),
          padding: const EdgeInsets.only(bottom: 34),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Row(
                  children: [
                    const Spacer(),
                    IconButton(
                      onPressed: onBuscar,
                      icon: const Icon(
                        Icons.search,
                        color: AppColors.oroClaro,
                        size: 26,
                      ),
                      padding: const EdgeInsets.only(right: 12),
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // El logo completo, en grande. Necesita fondo oscuro
                // para que el oro se lea.
                // El logo ya viene recortado: llena el alto que le des.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Image.asset(
                    'assets/logo_shelys.png',
                    height: 132,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'En boca de todos',
                  style: TextStyle(
                    color: AppColors.oro,
                    fontSize: 15,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Píldoras montadas sobre el borde inferior
        Positioned(
          left: 0,
          right: 0,
          bottom: -22,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _Pildora(
                  icono: Icons.schedule,
                  valor: pendientes,
                  etiqueta: 'Pendientes',
                ),
                const SizedBox(width: 8),
                _Pildora(
                  icono: Icons.check_circle_outline,
                  valor: listos,
                  etiqueta: 'Listos',
                ),
                const SizedBox(width: 8),
                _Pildora(
                  icono: Icons.inventory_2_outlined,
                  valor: entregados,
                  etiqueta: 'Entregados',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Pildora extends StatelessWidget {
  final IconData icono;
  final int valor;
  final String etiqueta;

  const _Pildora({
    required this.icono,
    required this.valor,
    required this.etiqueta,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.fondo,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.oro, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 15, color: AppColors.oroTexto),
            const SizedBox(width: 5),
            Text(
              '$valor',
              style: const TextStyle(
                color: AppColors.cereza,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                etiqueta,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
