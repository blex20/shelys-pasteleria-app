import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'pagina_principal.dart';
import 'login_page.dart';
import 'auth_service.dart';
import 'notification_helper.dart';
import 'firebase_options.dart';
import 'theme/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('1. Binding listo');
  // Inicializamos servicios críticos de manera segura
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print('2. Firebase listo');

  await initializeDateFormatting('es_ES', null);
  print('3. Date formatting listo');

  try {
    await NotificationHelper.init();
    print('4. Notificaciones listo');
  } catch (e) {
    print("Error al iniciar notificaciones: $e");
  }

  // Lanzamos la app inmediatamente para evitar la pantalla blanca
  print('5. Antes de runApp');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Shely's Pastelería",
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', 'ES')],
      locale: const Locale('es', 'ES'),
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.fondo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.vino,
          primary: AppColors.vino,
          secondary: AppColors.seleccionado,
          surface: AppColors.fondo,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: AppColors.vino,
          foregroundColor: AppColors.textoSobreVino,
          elevation: 0,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.vino,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.estadoAuth,
      builder: (context, snapshot) {
        print(
          'AuthGate — connectionState: ${snapshot.connectionState}, data: ${snapshot.data}, error: ${snapshot.error}',
        );
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.fondo,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.vino),
            ),
          );
        }

        if (snapshot.data == null) {
          return const LoginPage();
        }

        return FutureBuilder(
          future: AuthService.cargarUsuarioActual(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: AppColors.fondo,
                body: Center(
                  child: CircularProgressIndicator(color: AppColors.vino),
                ),
              );
            }

            final usuario = AuthService.usuarioActual;

            if (usuario == null || usuario.estaPendiente) {
              return const _PantallaPendiente();
            }

            return const PaginaPrincipal();
          },
        );
      },
    );
  }
}

class _PantallaPendiente extends StatelessWidget {
  const _PantallaPendiente();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: AppColors.seleccionado,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.vino, width: 2.5),
                ),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Cuenta Pendiente',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textoPrimario,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Tu cuenta está esperando aprobación del administrador.\nTe avisarán cuando tengas acceso.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 36),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.4),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextButton.icon(
                  onPressed: () async => await AuthService.cerrarSesion(),
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  label: const Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
