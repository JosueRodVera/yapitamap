import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository({required this.firebaseError});

  final Object? firebaseError;

  Stream<User?> get authStateChanges {
    if (firebaseError != null) return Stream<User?>.empty();
    return FirebaseAuth.instance.authStateChanges();
  }

  User? get currentUser =>
      firebaseError == null ? FirebaseAuth.instance.currentUser : null;

  Future<void> register({
    required String email,
    required String password,
  }) async {
    _ensureFirebase();
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signIn({required String email, required String password}) async {
    _ensureFirebase();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    _ensureFirebase();
    await FirebaseAuth.instance.signOut();
  }

  void _ensureFirebase() {
    if (firebaseError != null) {
      throw Exception(
        'Firebase no está configurado. Añade google-services.json '
        'e inicia nuevamente la aplicación.',
      );
    }
  }

  String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'El correo electrónico no es válido.';
        case 'user-disabled':
          return 'Esta cuenta fue deshabilitada.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Correo o contraseña incorrectos.';
        case 'email-already-in-use':
          return 'Ya existe una cuenta con este correo.';
        case 'weak-password':
          return 'La contraseña debe tener al menos 6 caracteres.';
        case 'too-many-requests':
          return 'Demasiados intentos. Espera un momento.';
        case 'network-request-failed':
          return 'No hay conexión con el servicio.';
        default:
          return error.message ?? 'No fue posible completar la operación.';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
