import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/restaurant.dart';
import '../repositories/restaurant_repository.dart';
import '../services/cloudinary_service.dart';

class RestaurantViewModel extends ChangeNotifier {
  RestaurantViewModel(this._repository) {
    _subscription = _repository.watchRestaurants().listen(
      (restaurants) {
        _restaurants = restaurants;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = error.toString();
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
    } catch (error) {
      _error = error.toString();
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
  }) async {
    return _save(() async {
      String imageUrl = '';
      if (imageBytes != null) {
        imageUrl =
            await _cloudinary.upload(
              imageBytes,
              'restaurant-${DateTime.now().millisecondsSinceEpoch}.jpg',
            ) ??
            '';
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
          createdBy: createdBy,
          createdAt: DateTime.now(),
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
      _error = error.toString();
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
