import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/restaurant.dart';
import '../repositories/restaurant_repository.dart';
import '../services/cloudinary_service.dart';
import 'auth_view_model.dart';

class RestaurantViewModel extends ChangeNotifier {
  RestaurantViewModel(this._repository, this._authViewModel) {
    _authViewModel.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final RestaurantRepository _repository;
  final AuthViewModel _authViewModel;
  final CloudinaryService _cloudinary = CloudinaryService();
  StreamSubscription<List<Restaurant>>? _subscription;
  StreamSubscription<List<Restaurant>>? _adminSubscription;
  StreamSubscription<List<Restaurant>>? _myRequestsSubscription;
  StreamSubscription<List<String>>? _favoriteSubscription;
  String? _sessionUid;
  int _sessionRevision = -1;
  bool _isAdmin = false;
  String? _accountError;
  String? _adminError;
  String? _notificationWarning;
  String? _reviewError;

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
  String? get accountError => _accountError;
  String? get adminError => _adminError;
  String? get notificationWarning => _notificationWarning;
  String? get reviewError => _reviewError;

  void _onAuthChanged() {
    updateSession(
      uid: _authViewModel.user?.uid,
      revision: _authViewModel.sessionRevision,
      isAdmin: _authViewModel.isAdmin,
    );
  }

  void updateSession({
    required String? uid,
    required int revision,
    required bool isAdmin,
  }) {
    final sessionChanged = revision != _sessionRevision || uid != _sessionUid;
    final roleChanged = isAdmin != _isAdmin;
    if (!sessionChanged && !roleChanged) return;

    if (sessionChanged) {
      _cancelSessionSubscriptions();
      _sessionUid = uid;
      _sessionRevision = revision;
      _restaurants = [];
      _allRestaurants = [];
      _myRequests = [];
      _favoriteIds = [];
      _error = null;
      _accountError = null;
      _adminError = null;
      _reviewError = null;
      _loading = uid != null;
    }

    _isAdmin = isAdmin;
    if (uid == null) {
      _loading = false;
      notifyListeners();
      return;
    }

    if (sessionChanged) {
      _watchApproved(uid, revision);
      _watchMyRequests(uid, revision);
      _watchFavorites(uid, revision);
    }
    if (isAdmin && (sessionChanged || roleChanged)) {
      _watchAdminRestaurants(uid, revision);
    } else if (roleChanged) {
      _adminSubscription?.cancel();
      _adminSubscription = null;
      _allRestaurants = [];
      _adminError = null;
    }
    notifyListeners();
  }

  void _watchApproved(String uid, int revision) {
    _subscription = _repository.watchApprovedRestaurants().listen(
      (restaurants) {
        if (!_isCurrentSession(uid, revision)) return;
        _restaurants = restaurants;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (!_isCurrentSession(uid, revision)) return;
        _loading = false;
        _error = _streamError(
          error,
          'No fue posible cargar los establecimientos.',
        );
        notifyListeners();
      },
    );
  }

  void _watchMyRequests(String uid, int revision) {
    _myRequestsSubscription = _repository
        .watchMyRequests(uid)
        .listen(
          (restaurants) {
            if (!_isCurrentSession(uid, revision)) return;
            _myRequests = restaurants;
            notifyListeners();
          },
          onError: (Object error) {
            if (!_isCurrentSession(uid, revision)) return;
            _accountError = _streamError(
              error,
              'No fue posible cargar tus solicitudes.',
            );
            notifyListeners();
          },
        );
  }

  void _watchFavorites(String uid, int revision) {
    _favoriteSubscription = _repository
        .watchFavoriteIds(uid)
        .listen(
          (ids) {
            if (!_isCurrentSession(uid, revision)) return;
            _favoriteIds = ids;
            _accountError = null;
            notifyListeners();
          },
          onError: (Object error) {
            if (!_isCurrentSession(uid, revision)) return;
            _accountError = _streamError(
              error,
              'No fue posible cargar tus favoritos.',
            );
            notifyListeners();
          },
        );
  }

  void _watchAdminRestaurants(String uid, int revision) {
    _adminError = null;
    _adminSubscription = _repository.watchAllRestaurants().listen(
      (restaurants) {
        if (!_isCurrentSession(uid, revision) || !_isAdmin) return;
        _allRestaurants = restaurants;
        _adminError = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (!_isCurrentSession(uid, revision) || !_isAdmin) return;
        _adminError = _streamError(
          error,
          'No fue posible cargar las solicitudes.',
        );
        notifyListeners();
      },
    );
  }

  bool _isCurrentSession(String uid, int revision) =>
      _sessionUid == uid && _sessionRevision == revision;

  String _streamError(Object error, String fallback) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'No tienes permiso para consultar estos establecimientos.';
    }
    if (error is FirebaseException && error.code == 'unauthenticated') {
      return 'La sesión expiró. Inicia sesión nuevamente.';
    }
    return fallback;
  }

  void _cancelSessionSubscriptions() {
    _subscription?.cancel();
    _adminSubscription?.cancel();
    _myRequestsSubscription?.cancel();
    _favoriteSubscription?.cancel();
    _subscription = null;
    _adminSubscription = null;
    _myRequestsSubscription = null;
    _favoriteSubscription = null;
  }

  Future<bool> setFavorite({
    required String uid,
    required String restaurantId,
    required bool favorite,
  }) async {
    if (uid != _sessionUid) {
      _accountError = 'La sesión cambió. Vuelve a iniciar sesión.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.setFavorite(
        uid: uid,
        restaurantId: restaurantId,
        favorite: favorite,
      );
      return true;
    } catch (error) {
      _accountError = _operationError(
        error,
        'No fue posible actualizar el favorito.',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> setRating({
    required String uid,
    required String restaurantId,
    required int rating,
  }) async {
    if (uid != _sessionUid || rating < 1 || rating > 5) {
      _accountError = uid != _sessionUid
          ? 'La sesión cambió. Vuelve a iniciar sesión.'
          : 'La puntuación debe estar entre 1 y 5.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.setRating(
        uid: uid,
        restaurantId: restaurantId,
        rating: rating,
      );
      if (uid != _sessionUid) return false;
      return true;
    } catch (error) {
      _accountError = _operationError(
        error,
        'No fue posible guardar la puntuación.',
      );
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
  }) async {
    if (uid != _sessionUid) return null;
    final revision = _sessionRevision;
    final rating = await _repository.getMyRating(
      uid: uid,
      restaurantId: restaurantId,
    );
    if (revision != _sessionRevision || uid != _sessionUid) return null;
    return rating;
  }

  String _operationError(Object error, String fallback) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Firestore denegó esta operación. Verifica las reglas publicadas.';
    }
    if (error is FirebaseException && error.code == 'unauthenticated') {
      return 'La sesión expiró. Inicia sesión nuevamente.';
    }
    return fallback;
  }

  Future<bool> approve(String id, String adminUid) async {
    if (!_isAdmin || adminUid != _sessionUid) {
      _reviewError = 'La sesión actual no tiene permisos de administrador.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.approveRestaurant(id, adminUid);
      _reviewError = null;
      return true;
    } catch (error) {
      _reviewError = _operationError(
        error,
        'No fue posible aprobar el establecimiento.',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> reject(String id, String adminUid, String reason) async {
    if (!_isAdmin || adminUid != _sessionUid) {
      _reviewError = 'La sesión actual no tiene permisos de administrador.';
      notifyListeners();
      return false;
    }
    if (reason.trim().isEmpty) {
      _reviewError = 'Debes indicar el motivo del rechazo.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.rejectRestaurant(id, adminUid, reason);
      _reviewError = null;
      return true;
    } catch (error) {
      _reviewError = _operationError(
        error,
        'No fue posible rechazar el establecimiento.',
      );
      notifyListeners();
      return false;
    }
  }

  Future<Restaurant?> getRestaurant(String id) async {
    final revision = _sessionRevision;
    final uid = _sessionUid;
    try {
      final restaurant = await _repository.getRestaurant(id);
      if (revision != _sessionRevision || uid != _sessionUid) return null;
      return restaurant;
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
    _notificationWarning = null;
    return _save(() async {
      if (createdBy != _sessionUid || createdBy.isEmpty) {
        throw StateError('La sesión cambió. Vuelve a iniciar sesión.');
      }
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
      try {
        await _repository.createNewRequestNotification(
          restaurantId: restaurantId,
          restaurantName: name,
          requesterUid: createdBy,
        );
      } catch (error) {
        _notificationWarning =
            error is FirebaseException && error.code == 'permission-denied'
            ? 'Se guardó el establecimiento, pero Firestore denegó '
                  'notifications/$restaurantId. Revisa las reglas publicadas.'
            : _operationError(
                error,
                'Se guardó el establecimiento, pero no se creó '
                'notifications/$restaurantId.',
              );
        notifyListeners();
      }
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
    _authViewModel.removeListener(_onAuthChanged);
    _cancelSessionSubscriptions();
    super.dispose();
  }
}
