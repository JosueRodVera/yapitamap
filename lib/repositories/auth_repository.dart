import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository({required this.firebaseError});

  final Object? firebaseError;

  Stream<User?> get authStateChanges {
    if (firebaseError != null) return Stream<User?>.empty();
    return FirebaseAuth.instance.authStateChanges().asyncMap((user) async {
      if (user != null) await _ensureUserProfile(user);
      return user;
    });
  }

  User? get currentUser =>
      firebaseError == null ? FirebaseAuth.instance.currentUser : null;

  Future<void> register({
    required String email,
    required String password,
  }) async {
    _ensureFirebase();
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
    final user = credential.user;
    if (user != null) await _ensureUserProfile(user);
  }

  Future<void> signIn({required String email, required String password}) async {
    _ensureFirebase();
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) await _ensureUserProfile(user);
  }

  Future<void> signOut() async {
    _ensureFirebase();
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _ensureUserProfile(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (snapshot.exists) return;

    await ref.set({
      'uid': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'role': 'user',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String> getRole(User user) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    return (snapshot.data()?['role'] as String?) == 'admin' ? 'admin' : 'user';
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
          return 'No fue posible completar la operación de acceso.';
      }
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'No tienes permiso para realizar esta operación.';
        case 'unauthenticated':
          return 'Inicia sesión para continuar.';
        case 'unavailable':
          return 'El servicio no está disponible temporalmente.';
        default:
          return 'Ocurrió un error con los datos. Inténtalo nuevamente.';
      }
    }
    return 'No fue posible completar la operación.';
  }
}
