import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository) {
    _subscription = _repository.authStateChanges.listen((user) async {
      _user = user;
      _initialized = true;
      if (user == null) {
        _role = 'user';
      } else {
        try {
          _role = await _repository.getRole(user);
        } catch (_) {
          _role = 'user';
        }
      }
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  StreamSubscription<User?>? _subscription;

  User? _user;
  bool _initialized = false;
  bool _loading = false;
  String? _error;
  String _role = 'user';

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAdmin => _role == 'admin';

  Future<bool> register(String email, String password) =>
      _run(() => _repository.register(email: email, password: password));

  Future<bool> signIn(String email, String password) =>
      _run(() => _repository.signIn(email: email, password: password));

  Future<void> signOut() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.signOut();
    } catch (error) {
      _error = _repository.messageFor(error);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> _run(Future<void> Function() operation) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (error) {
      _error = _repository.messageFor(error);
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
