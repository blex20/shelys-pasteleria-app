import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ShelysBottomNav extends StatelessWidget {
  final int indiceActual;
  final ValueChanged<int> onSeleccion;
  final VoidCallback onNuevoPedido;

  const ShelysBottomNav({
    super.key,
    required this.indiceActual,
    required this.onSeleccion,
    required this.onNuevoPedido,
  });

  static const _items = <({IconData icono, String etiqueta})>[
    (icono: Icons.receipt_long, etiqueta: 'Pedidos'),
    (icono: Icons.folder_outlined, etiqueta: 'Archivos'),
    (icono: Icons.notifications_none, etiqueta: 'Alertas'),
    (icono: Icons.bar_chart, etiqueta: 'Stats'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Alto de la barra + la mitad del FAB que sobresale
      height: 106,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // --- La barra ---
          Container(
            height: 74,
            decoration: const BoxDecoration(
              color: AppColors.superficieCrema,
              border: Border(top: BorderSide(color: AppColors.borde)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  _item(0),
                  _item(1),
                  // Hueco central para el FAB
                  const SizedBox(width: 76),
                  _item(2),
                  _item(3),
                ],
              ),
            ),
          ),

          // --- El FAB, flotando por encima ---
          Positioned(
            bottom: 46,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onNuevoPedido,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradienteOro,
                    shape: BoxShape.circle,
                    // Aro crema: separa el boton de la barra
                    border: Border.all(color: AppColors.fondo, width: 4),
                  ),
                  child: const Icon(
                    Icons.add,
                    color: AppColors.cereza,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(int i) {
    final activo = i == indiceActual;
    final color = activo ? AppColors.cereza : AppColors.oroTexto;

    return Expanded(
      child: InkWell(
        onTap: () => onSeleccion(i),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: activo ? AppColors.seleccionado : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_items[i].icono, size: 22, color: color),
                const SizedBox(height: 3),
                Text(
                  _items[i].etiqueta,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    fontWeight: activo ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
