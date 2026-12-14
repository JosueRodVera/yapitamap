import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yapitamap/repositories/auth_repository.dart';
import 'package:yapitamap/viewmodels/auth_view_model.dart';

void main() {
  test(
    'a late role lookup cannot grant the previous user admin access',
    () async {
      final repository = _FakeAuthRepository();
      final userARole = Completer<String>();
      final userBRole = Completer<String>();
      repository.roleResults
        ..['user-a'] = userARole
        ..['user-b'] = userBRole;
      final viewModel = AuthViewModel(repository);
      addTearDown(() async {
        viewModel.dispose();
        await repository.dispose();
      });

      repository.emit(_FakeUser('user-a'));
      await pumpEventQueue();
      expect(viewModel.user?.uid, 'user-a');
      expect(viewModel.roleLoading, isTrue);

      repository.emit(_FakeUser('user-b'));
      await pumpEventQueue();
      expect(viewModel.user?.uid, 'user-b');
      expect(viewModel.isAdmin, isFalse);

      userARole.complete('admin');
      await pumpEventQueue();
      expect(viewModel.user?.uid, 'user-b');
      expect(viewModel.isAdmin, isFalse);

      userBRole.complete('user');
      await pumpEventQueue();
      expect(viewModel.isAdmin, isFalse);
      expect(viewModel.roleLoading, isFalse);
    },
  );

  test('a new session loads the role for its authenticated UID', () async {
    final repository = _FakeAuthRepository();
    final adminRole = Completer<String>();
    repository.roleResults['admin-user'] = adminRole;
    final viewModel = AuthViewModel(repository);
    addTearDown(() async {
      viewModel.dispose();
      await repository.dispose();
    });

    repository.emit(_FakeUser('admin-user'));
    await pumpEventQueue();
    adminRole.complete('admin');
    await pumpEventQueue();

    expect(viewModel.user?.uid, 'admin-user');
    expect(viewModel.isAdmin, isTrue);
    expect(viewModel.roleLoading, isFalse);
  });
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(firebaseError: null);

  final _authChanges = StreamController<User?>();
  final roleResults = <String, Completer<String>>{};

  @override
  Stream<User?> get authStateChanges => _authChanges.stream;

  @override
  Future<String> getRole(User user) => roleResults[user.uid]!.future;

  @override
  String messageFor(Object error) => error.toString();

  void emit(User? user) => _authChanges.add(user);

  Future<void> dispose() => _authChanges.close();
}

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
