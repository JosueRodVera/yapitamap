import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yapitamap/models/restaurant.dart';
import 'package:yapitamap/repositories/auth_repository.dart';
import 'package:yapitamap/repositories/restaurant_repository.dart';
import 'package:yapitamap/viewmodels/auth_view_model.dart';
import 'package:yapitamap/viewmodels/restaurant_view_model.dart';

void main() {
  test(
    'notification failure does not turn a saved restaurant into a failure',
    () async {
      final authRepository = _FakeAuthRepository(role: 'user');
      final authViewModel = AuthViewModel(authRepository);
      authRepository.emit(_FakeUser('owner'));
      await pumpEventQueue();

      final restaurantRepository = _FakeRestaurantRepository();
      final viewModel = RestaurantViewModel(
        restaurantRepository,
        authViewModel,
      );
      addTearDown(() async {
        viewModel.dispose();
        authViewModel.dispose();
        await authRepository.dispose();
      });

      final created = await viewModel.create(
        name: 'Yapa Restaurant',
        description: 'Local test restaurant',
        category: 'Restaurante',
        address: 'Centro',
        latitude: -16.398,
        longitude: -71.535,
        createdBy: 'owner',
      );

      expect(created, isTrue);
      expect(restaurantRepository.createCalls, 1);
      expect(restaurantRepository.notificationCalls, 1);
      expect(viewModel.error, isNull);
      expect(
        viewModel.notificationWarning,
        contains('notifications/restaurant-id'),
      );
    },
  );

  test('a normal user cannot approve through the view model', () async {
    final authRepository = _FakeAuthRepository(role: 'user');
    final authViewModel = AuthViewModel(authRepository);
    authRepository.emit(_FakeUser('user-a'));
    await pumpEventQueue();

    final restaurantRepository = _FakeRestaurantRepository();
    final viewModel = RestaurantViewModel(restaurantRepository, authViewModel);
    addTearDown(() async {
      viewModel.dispose();
      authViewModel.dispose();
      await authRepository.dispose();
    });

    final approved = await viewModel.approve('restaurant-id', 'user-a');

    expect(approved, isFalse);
    expect(restaurantRepository.approveCalls, 0);
    expect(viewModel.reviewError, contains('administrador'));
  });
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({required this.role}) : super(firebaseError: null);

  final String role;
  final _authChanges = StreamController<User?>();

  @override
  Stream<User?> get authStateChanges => _authChanges.stream;

  @override
  Future<String> getRole(User user) async => role;

  @override
  String messageFor(Object error) => error.toString();

  void emit(User? user) => _authChanges.add(user);

  Future<void> dispose() => _authChanges.close();
}

class _FakeRestaurantRepository extends RestaurantRepository {
  int createCalls = 0;
  int notificationCalls = 0;
  int approveCalls = 0;

  @override
  Stream<List<Restaurant>> watchApprovedRestaurants() =>
      const Stream<List<Restaurant>>.empty();

  @override
  Stream<List<Restaurant>> watchMyRequests(String uid) =>
      const Stream<List<Restaurant>>.empty();

  @override
  Stream<List<String>> watchFavoriteIds(String uid) =>
      const Stream<List<String>>.empty();

  @override
  Stream<List<Restaurant>> watchAllRestaurants() =>
      const Stream<List<Restaurant>>.empty();

  @override
  Future<String> createRestaurant(Restaurant restaurant) async {
    createCalls++;
    return 'restaurant-id';
  }

  @override
  Future<void> createNewRequestNotification({
    required String restaurantId,
    required String restaurantName,
    required String requesterUid,
  }) async {
    notificationCalls++;
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
  }

  @override
  Future<void> approveRestaurant(String id, String adminUid) async {
    approveCalls++;
  }
}

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
