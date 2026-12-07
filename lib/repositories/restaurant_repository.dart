import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/restaurant.dart';

class RestaurantRepository {
  RestaurantRepository([this._firestore]);

  FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ??= FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _db.collection('restaurants');

  Stream<List<Restaurant>> watchRestaurants() {
    return _restaurants
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Restaurant.fromSnapshot(document))
              .toList(),
        );
  }

  Future<List<Restaurant>> fetchRestaurants() async {
    final snapshot = await _restaurants
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((document) => Restaurant.fromSnapshot(document))
        .toList();
  }

  Future<Restaurant> getRestaurant(String id) async {
    final snapshot = await _restaurants.doc(id).get();
    return Restaurant.fromSnapshot(snapshot);
  }

  Future<String> createRestaurant(Restaurant restaurant) async {
    final document = await _restaurants.add(restaurant.toFirestore());
    return document.id;
  }

  Future<void> updateRestaurant(Restaurant restaurant) async {
    await _restaurants.doc(restaurant.id).update(restaurant.toFirestore());
  }

  Future<void> deleteRestaurant(String id) async {
    await _restaurants.doc(id).delete();
  }
}
