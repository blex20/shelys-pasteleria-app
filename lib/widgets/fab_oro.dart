import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class FabOro extends StatelessWidget {
  final VoidCallback onTap;
  const FabOro({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
            gradient: AppColors.gradienteOro,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.add, color: AppColors.cereza, size: 30),
        ),
      ),
    );
  }
}
