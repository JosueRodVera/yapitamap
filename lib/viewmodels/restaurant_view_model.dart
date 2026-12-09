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

  List<Restaurant> _restaurants = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Restaurant> get restaurants => _restaurants;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  bool get cloudinaryConfigured => _cloudinary.isConfigured;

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
  }) {
    return _save(() async {
      var imageUrl = '';
      var imageUrls = <String>[];
      var imagePublicIds = <String>[];
      if (imageBytes != null) {
        final upload = await _cloudinary.upload(
          imageBytes,
          imageFileName ??
              'restaurant-${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        imageUrl = upload.secureUrl;
        imageUrls = [upload.secureUrl];
        imagePublicIds = [upload.publicId];
      }
      await _repository.createRestaurant(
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
    });
  }

  Future<bool> update(Restaurant restaurant) async {
    return _save(() => _repository.updateRestaurant(restaurant));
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
    super.dispose();
  }
}
