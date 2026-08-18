import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'theme/app_colors.dart';

class AjustesPage extends StatelessWidget {
  const AjustesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final usuario = AuthService.usuarioActual;
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── HEADER ───────────────────────────────
          SliverAppBar(
            expandedHeight: 130 + topPadding,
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
                  padding: EdgeInsets.fromLTRB(16, topPadding + 60, 16, 16),
                  child: Row(
                    children: [
                      // Avatar del usuario
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.seleccionado.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.textoSobreVino.withValues(
                              alpha: 0.4,
                            ),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            (usuario?.nombre.isNotEmpty == true)
                                ? usuario!.nombre[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoSobreVino,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              usuario?.nombre ?? 'Usuario',
                              style: const TextStyle(
                                color: AppColors.textoSobreVino,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              usuario?.email ?? '',
                              style: TextStyle(
                                color: AppColors.textoSobreVino.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 5),
                            _chipRol(
                              usuario?.rol ?? RolUsuario.pendiente,
                              onHeader: true,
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
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── GESTIÓN DE USUARIOS (solo admin) ──
                if (usuario?.esAdmin == true) ...[
                  _seccionTitulo('Usuarios registrados', Icons.group_rounded),
                  const SizedBox(height: 10),
                  StreamBuilder<QuerySnapshot>(
                    stream: AuthService.streamUsuarios(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(
                              color: AppColors.vino,
                            ),
                          ),
                        );
                      }
                      if (!snap.hasData || snap.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.superficie,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borde),
                          ),
                          child: const Center(
                            child: Text(
                              'Sin usuarios aún',
                              style: TextStyle(color: AppColors.textoSecundario),
                            ),
                          ),
                        );
                      }
                      final docs = snap.data!.docs;
                      return Container(
                        decoration: BoxDecoration(
                          color: AppColors.superficie,
                          borderRadius: BorderRadius.circular(14),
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
                          children: docs.asMap().entries.map((entry) {
                            final i = entry.key;
                            final doc = entry.value;
                            final data = doc.data() as Map<String, dynamic>;
                            final u = UsuarioApp.fromDoc(data, doc.id);
                            final esMismo = u.uid == usuario?.uid;

                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: AppColors.seleccionado
                                              .withValues(alpha: 0.4),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            u.nombre.isNotEmpty
                                                ? u.nombre[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textoPrimario,
                                              fontSize: 16,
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
                                              u.nombre,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: AppColors.textoPrimario,
                                              ),
                                            ),
                                            Text(
                                              u.email,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.textoSecundario,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!esMismo)
                                        _selectorRol(context, u)
                                      else
                                        _chipRol(u.rol),
                                    ],
                                  ),
                                ),
                                if (i < docs.length - 1)
                                  Divider(
                                    color: AppColors.borde.withValues(
                                      alpha: 0.4,
                                    ),
                                    height: 1,
                                  ),
                              ],
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  // Leyenda de roles
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.seleccionado.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.seleccionado,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.oroTexto,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Roles de acceso',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textoPrimario,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _filaRol(
                          '🟤',
                          'Admin',
                          'Acceso completo (pedidos + estadísticas)',
                        ),
                        const SizedBox(height: 5),
                        _filaRol('🟢', 'Auxiliar', 'Puede ver y crear pedidos'),
                        const SizedBox(height: 5),
                        _filaRol(
                          '🟡',
                          'Pendiente',
                          'Sin acceso hasta ser aprobado',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // ── CERRAR SESIÓN ─────────────────────
                _seccionTitulo('Sesión', Icons.logout_rounded),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    final confirmar = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => Dialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: AppColors.error,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                '¿Cerrar sesión?',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoPrimario,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Tendrás que volver a iniciar sesión para usar la app.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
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
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                          color: AppColors.borde,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                      ),
                                      child: const Text(
                                        'Cancelar',
                                        style: TextStyle(
                                          color: AppColors.textoSecundario,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.error,
                                        foregroundColor:
                                            AppColors.textoSobreVino,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        elevation: 0,
                                      ),
                                      child: const Text(
                                        'Cerrar sesión',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                    if (confirmar == true) {
                      await AuthService.cerrarSesion();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.superficie,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: AppColors.error,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cerrar sesión',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.error,
                                ),
                              ),
                              Text(
                                'Salir de la cuenta actual',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ]),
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

  Widget _filaRol(String emoji, String nombre, String descripcion) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 6),
        Text(
          '$nombre — ',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textoPrimario,
          ),
        ),
        Expanded(
          child: Text(
            descripcion,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textoSecundario,
            ),
          ),
        ),
      ],
    );
  }

  static Widget _chipRol(RolUsuario rol, {bool onHeader = false}) {
    final color = rol == RolUsuario.admin
        ? AppColors.vino
        : rol == RolUsuario.empleado
        ? AppColors.listo
        : AppColors.pendiente;
    final texto = rol == RolUsuario.admin
        ? 'Admin'
        : rol == RolUsuario.empleado
        ? 'Empleado'
        : 'Pendiente';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: onHeader
            ? AppColors.textoSobreVino.withValues(alpha: 0.2)
            : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: onHeader
              ? AppColors.textoSobreVino.withValues(alpha: 0.4)
              : color.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: onHeader ? AppColors.textoSobreVino : color,
        ),
      ),
    );
  }

  static Widget _selectorRol(BuildContext context, UsuarioApp u) {
    return PopupMenuButton<String>(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.borde.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borde),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _chipRol(u.rol),
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: AppColors.textoSecundario,
              size: 18,
            ),
          ],
        ),
      ),
      onSelected: (nuevoRol) async {
        await AuthService.cambiarRol(u.uid, nuevoRol);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Rol de ${u.nombre} actualizado a $nuevoRol'),
              backgroundColor: AppColors.vino,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              margin: const EdgeInsets.all(20),
            ),
          );
        }
      },
      itemBuilder: (_) => [
        _menuItemRol(
          'admin',
          Icons.admin_panel_settings_rounded,
          'Admin',
          AppColors.vino,
        ),
        _menuItemRol(
          'empleado',
          Icons.person_rounded,
          'Empleado',
          AppColors.listo,
        ),
        _menuItemRol(
          'pendiente',
          Icons.hourglass_empty_rounded,
          'Pendiente',
          AppColors.pendiente,
        ),
      ],
    );
  }

  static PopupMenuItem<String> _menuItemRol(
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
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            texto,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
