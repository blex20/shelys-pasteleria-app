import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Roles disponibles en la app
enum RolUsuario { admin, empleado, pendiente }

/// Datos del usuario actual
class UsuarioApp {
  final String uid;
  final String email;
  final String nombre;
  final RolUsuario rol;

  const UsuarioApp({
    required this.uid,
    required this.email,
    required this.nombre,
    required this.rol,
  });

  bool get esAdmin => rol == RolUsuario.admin;
  bool get esEmpleado => rol == RolUsuario.empleado;
  bool get estaPendiente => rol == RolUsuario.pendiente;

  factory UsuarioApp.fromDoc(Map<String, dynamic> data, String uid) {
    final rolStr = data['rol'] as String? ?? 'pendiente';
    final rol = rolStr == 'admin'
        ? RolUsuario.admin
        : rolStr == 'empleado'
        ? RolUsuario.empleado
        : RolUsuario.pendiente;
    return UsuarioApp(
      uid: uid,
      email: data['email'] as String? ?? '',
      nombre: data['nombre'] as String? ?? '',
      rol: rol,
    );
  }
}

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  // Usuario actual en memoria
  static UsuarioApp? usuarioActual;

  /// Stream del estado de autenticación
  static Stream<User?> get estadoAuth => _auth.authStateChanges();

  /// Registrar nuevo usuario — queda como "pendiente" hasta que el admin apruebe
  static Future<String?> registrar({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = cred.user!.uid;

      // Verificar si ya existe algún usuario admin; si no, este es el primero → admin
      final admins = await _db
          .collection('usuarios')
          .where('rol', isEqualTo: 'admin')
          .limit(1)
          .get();

      final rol = admins.docs.isEmpty ? 'admin' : 'pendiente';

      await _db.collection('usuarios').doc(uid).set({
        'email': email,
        'nombre': nombre,
        'rol': rol,
        'fechaRegistro': FieldValue.serverTimestamp(),
        'uid': uid,
      });

      await cargarUsuarioActual();
      return null; // sin error
    } on FirebaseAuthException catch (e) {
      return _mensajeError(e.code);
    }
  }

  /// Iniciar sesión
  static Future<String?> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      await cargarUsuarioActual();
      return null;
    } on FirebaseAuthException catch (e) {
      return _mensajeError(e.code);
    }
  }

  /// Cerrar sesión
  static Future<void> cerrarSesion() async {
    usuarioActual = null;
    await _auth.signOut();
  }

  /// Cargar datos del usuario desde Firestore
  static Future<void> cargarUsuarioActual() async {
    final user = _auth.currentUser;
    if (user == null) {
      usuarioActual = null;
      return;
    }
    final doc = await _db.collection('usuarios').doc(user.uid).get();
    if (doc.exists) {
      usuarioActual = UsuarioApp.fromDoc(doc.data()!, user.uid);
    }
  }

  /// Cambiar rol de un usuario (solo admin)
  static Future<void> cambiarRol(String uid, String nuevoRol) async {
    await _db.collection('usuarios').doc(uid).update({'rol': nuevoRol});
  }

  /// Stream de todos los usuarios (para pantalla de ajustes del admin)
  static Stream<QuerySnapshot> streamUsuarios() {
    return _db
        .collection('usuarios')
        .orderBy('fechaRegistro', descending: false)
        .snapshots();
  }

  static String _mensajeError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Este correo ya está registrado.';
      case 'invalid-email':
        return 'El correo no es válido.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'user-not-found':
        return 'No existe una cuenta con ese correo.';
      case 'wrong-password':
        return 'Contraseña incorrecta.';
      case 'too-many-requests':
        return 'Demasiados intentos. Intenta más tarde.';
      default:
        return 'Error: $code';
    }
  }
}
