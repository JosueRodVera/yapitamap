import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository) {
    _subscription = _repository.authStateChanges.listen(
      _handleAuthChange,
      onError: _handleAuthError,
    );
  }

  final AuthRepository _repository;
  StreamSubscription<User?>? _subscription;

  User? _user;
  bool _initialized = false;
  bool _loading = false;
  bool _roleLoading = false;
  String? _error;
  String _role = 'user';
  int _sessionRevision = 0;
  bool _disposed = false;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initialized => _initialized;
  bool get loading => _loading;
  bool get roleLoading => _roleLoading;
  String? get error => _error;
  bool get isAdmin => _role == 'admin';
  int get sessionRevision => _sessionRevision;

  void _handleAuthChange(User? user) {
    final uidChanged = _user?.uid != user?.uid;
    if (uidChanged || !_initialized) {
      _sessionRevision++;
      _role = 'user';
      _error = null;
    }
    _user = user;
    _initialized = true;
    _roleLoading = user != null;
    notifyListeners();

    if (user != null) {
      _loadRole(user, _sessionRevision);
    }
  }

  Future<void> _loadRole(User user, int revision) async {
    try {
      final role = await _repository.getRole(user);
      if (_disposed || revision != _sessionRevision || _user?.uid != user.uid) {
        return;
      }
      _role = role;
    } catch (error) {
      if (_disposed || revision != _sessionRevision || _user?.uid != user.uid) {
        return;
      }
      _role = 'user';
      _error = _repository.messageFor(error);
    } finally {
      if (!_disposed &&
          revision == _sessionRevision &&
          _user?.uid == user.uid) {
        _roleLoading = false;
        notifyListeners();
      }
    }
  }

  void _handleAuthError(Object error, StackTrace stackTrace) {
    if (_disposed) return;
    _error = _repository.messageFor(error);
    _initialized = true;
    _role = 'user';
    _roleLoading = false;
    notifyListeners();
  }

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
      _error = null;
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
      _error = null;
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
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
