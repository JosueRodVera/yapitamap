import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/restaurant.dart';

class RestaurantRepository {
  RestaurantRepository([this._firestore]);

  FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ??= FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _db.collection('restaurants');

  Stream<List<Restaurant>> watchApprovedRestaurants() {
    return _restaurants
        .where('status', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Restaurant.fromSnapshot(document))
              .toList(),
        );
  }

  Stream<List<Restaurant>> watchMyRequests(String uid) {
    return _restaurants
        .where('createdBy', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Restaurant.fromSnapshot(document))
              .toList(),
        );
  }

  Future<List<Restaurant>> fetchApprovedRestaurants() async {
    final snapshot = await _restaurants
        .where('status', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((document) => Restaurant.fromSnapshot(document))
        .toList();
  }

  Future<Restaurant?> getRestaurant(String id) async {
    final snapshot = await _restaurants.doc(id).get();
    if (!snapshot.exists) return null;
    return Restaurant.fromSnapshot(snapshot);
  }

  Future<String> createRestaurant(Restaurant restaurant) async {
    final data = restaurant.toFirestore()
      ..['status'] = 'pending'
      ..['rejectionReason'] = ''
      ..['reviewedBy'] = null
      ..['reviewedAt'] = null;
    final document = await _restaurants.add(data);
    return document.id;
  }

  Future<void> updateRestaurant(Restaurant restaurant) async {
    await _restaurants.doc(restaurant.id).update(restaurant.toFirestore());
  }

  Future<void> resubmitRejectedRestaurant(Restaurant restaurant) async {
    await _restaurants.doc(restaurant.id).update({
      ...restaurant.toFirestore(),
      'status': 'pending',
      'rejectionReason': '',
      'reviewedBy': null,
      'reviewedAt': null,
    });
  }

  Future<void> deleteRestaurant(String id) async {
    await _restaurants.doc(id).delete();
  }
}
