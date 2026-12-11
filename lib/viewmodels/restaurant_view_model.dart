import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/restaurant.dart';
import '../repositories/restaurant_repository.dart';
import '../services/cloudinary_service.dart';

class RestaurantViewModel extends ChangeNotifier {
  RestaurantViewModel(this._repository) {
    _subscription = _repository.watchApprovedRestaurants().listen(
      (restaurants) {
        _restaurants = restaurants;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = 'No fue posible cargar los establecimientos.';
        notifyListeners();
      },
    );
  }

  final RestaurantRepository _repository;
  final CloudinaryService _cloudinary = CloudinaryService();
  StreamSubscription<List<Restaurant>>? _subscription;
  StreamSubscription<List<Restaurant>>? _adminSubscription;
  StreamSubscription<List<Restaurant>>? _myRequestsSubscription;
  StreamSubscription<List<String>>? _favoriteSubscription;

  List<Restaurant> _restaurants = [];
  List<Restaurant> _allRestaurants = [];
  List<Restaurant> _myRequests = [];
  List<String> _favoriteIds = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Restaurant> get restaurants => _restaurants;
  List<Restaurant> get allRestaurants => _allRestaurants;
  List<Restaurant> get myRequests => _myRequests;
  List<String> get favoriteIds => _favoriteIds;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  bool get cloudinaryConfigured => _cloudinary.isConfigured;

  void startMyRequestsStream(String uid) {
    _myRequestsSubscription ??= _repository
        .watchMyRequests(uid)
        .listen(
          (restaurants) {
            _myRequests = restaurants;
            notifyListeners();
          },
          onError: (_) {
            _error = 'No fue posible cargar tus solicitudes.';
            notifyListeners();
          },
        );
  }

  void startFavoritesStream(String uid) {
    _favoriteSubscription?.cancel();
    _favoriteSubscription = _repository
        .watchFavoriteIds(uid)
        .listen(
          (ids) {
            _favoriteIds = ids;
            notifyListeners();
          },
          onError: (_) {
            _error = 'No fue posible cargar tus favoritos.';
            notifyListeners();
          },
        );
  }

  Future<bool> setFavorite({
    required String uid,
    required String restaurantId,
    required bool favorite,
  }) async {
    try {
      await _repository.setFavorite(
        uid: uid,
        restaurantId: restaurantId,
        favorite: favorite,
      );
      return true;
    } catch (_) {
      _error = 'No fue posible actualizar el favorito.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> setRating({
    required String uid,
    required String restaurantId,
    required int rating,
  }) async {
    try {
      await _repository.setRating(
        uid: uid,
        restaurantId: restaurantId,
        rating: rating,
      );
      return true;
    } catch (_) {
      _error = 'No fue posible guardar la puntuación.';
      notifyListeners();
      return false;
    }
  }

  Stream<bool> watchFavorite({
    required String uid,
    required String restaurantId,
  }) => _repository.watchFavorite(uid: uid, restaurantId: restaurantId);

  Stream<Map<String, dynamic>> watchRating(String restaurantId) =>
      _repository.watchRating(restaurantId);

  Stream<List<Map<String, dynamic>>> watchNotifications() =>
      _repository.watchNotifications();

  Future<void> markNotificationRead(String notificationId) =>
      _repository.markNotificationRead(notificationId);

  Future<int?> getMyRating({
    required String uid,
    required String restaurantId,
  }) => _repository.getMyRating(uid: uid, restaurantId: restaurantId);

  void startAdminStream() {
    _adminSubscription ??= _repository.watchAllRestaurants().listen(
      (restaurants) {
        _allRestaurants = restaurants;
        notifyListeners();
      },
      onError: (_) {
        _error = 'No fue posible cargar las solicitudes.';
        notifyListeners();
      },
    );
  }

  Future<bool> approve(String id, String adminUid) async {
    try {
      await _repository.approveRestaurant(id, adminUid);
      return true;
    } catch (_) {
      _error = 'No fue posible aprobar el establecimiento.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> reject(String id, String adminUid, String reason) async {
    if (reason.trim().isEmpty) {
      _error = 'Debes indicar el motivo del rechazo.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.rejectRestaurant(id, adminUid, reason);
      return true;
    } catch (_) {
      _error = 'No fue posible rechazar el establecimiento.';
      notifyListeners();
      return false;
    }
  }

  Future<Restaurant?> getRestaurant(String id) async {
    try {
      return await _repository.getRestaurant(id);
    } catch (_) {
      _error = 'No fue posible cargar el establecimiento.';
      notifyListeners();
      return null;
    }
  }

  Future<bool> create({
    required String name,
    required String description,
    required String category,
    required String address,
    required double latitude,
    required double longitude,
    required String createdBy,
    Uint8List? imageBytes,
    String? imageFileName,
    List<Uint8List>? imageBytesList,
    List<String>? imageNames,
  }) {
    return _save(() async {
      var imageUrl = '';
      var imageUrls = <String>[];
      var imagePublicIds = <String>[];
      final bytesItems =
          imageBytesList ??
          (imageBytes != null ? <Uint8List>[imageBytes] : const <Uint8List>[]);
      final namesItems =
          imageNames ??
          (imageFileName != null ? <String>[imageFileName] : const <String>[]);
      for (var index = 0; index < bytesItems.length; index++) {
        final upload = await _cloudinary.upload(
          bytesItems[index],
          namesItems.length > index
              ? namesItems[index]
              : 'restaurant-${DateTime.now().millisecondsSinceEpoch}-$index.jpg',
        );
        imageUrl = upload.secureUrl;
        imageUrls.add(upload.secureUrl);
        imagePublicIds.add(upload.publicId);
      }
      final restaurantId = await _repository.createRestaurant(
        Restaurant(
          id: '',
          name: name,
          description: description,
          category: category,
          address: address,
          latitude: latitude,
          longitude: longitude,
          imageUrl: imageUrl,
          imageUrls: imageUrls,
          imagePublicIds: imagePublicIds,
          createdBy: createdBy,
          createdAt: DateTime.now(),
          status: 'pending',
        ),
      );
      await _repository.createNewRequestNotification(
        restaurantId: restaurantId,
        restaurantName: name,
        requesterUid: createdBy,
      );
    });
  }

  Future<bool> update(Restaurant restaurant) async {
    return _save(() => _repository.updateRestaurant(restaurant));
  }

  Future<bool> resubmit(Restaurant restaurant) async {
    return _save(
      () => _repository.resubmitRejectedRestaurant(
        restaurant.copyWith(status: 'pending'),
      ),
    );
  }

  Future<bool> delete(String id) async {
    return _save(() => _repository.deleteRestaurant(id));
  }

  Future<bool> _save(Future<void> Function() operation) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (error) {
      _error = error is Exception
          ? error.toString().replaceFirst('Exception: ', '')
          : 'No fue posible guardar el establecimiento.';
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _adminSubscription?.cancel();
    _myRequestsSubscription?.cancel();
    _favoriteSubscription?.cancel();
    super.dispose();
  }
}
