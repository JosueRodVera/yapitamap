import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/restaurant.dart';

class RestaurantRepository {
  RestaurantRepository([this._firestore]);

  FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ??= FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _db.collection('restaurants');

  Stream<List<Restaurant>> watchApprovedRestaurants() {
    return _restaurants.where('status', isEqualTo: 'approved').snapshots().map((
      snapshot,
    ) {
      final restaurants = snapshot.docs
          .map((document) => Restaurant.fromSnapshot(document))
          .toList();
      restaurants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return restaurants;
    });
  }

  Stream<List<Restaurant>> watchMyRequests(String uid) {
    return _restaurants.where('createdBy', isEqualTo: uid).snapshots().map((
      snapshot,
    ) {
      final restaurants = snapshot.docs
          .map((document) => Restaurant.fromSnapshot(document))
          .toList();
      restaurants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return restaurants;
    });
  }

  Stream<List<Restaurant>> watchAllRestaurants() {
    return _restaurants.snapshots().map((snapshot) {
      final restaurants = snapshot.docs
          .map((document) => Restaurant.fromSnapshot(document))
          .toList();
      restaurants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return restaurants;
    });
  }

  Future<void> approveRestaurant(String id, String adminUid) async {
    await _restaurants.doc(id).update({
      'status': 'approved',
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'rejectionReason': '',
    });
  }

  Future<void> rejectRestaurant(
    String id,
    String adminUid,
    String reason,
  ) async {
    await _restaurants.doc(id).update({
      'status': 'rejected',
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'rejectionReason': reason.trim(),
    });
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

  Stream<bool> watchFavorite({
    required String uid,
    required String restaurantId,
  }) {
    return _db
        .collection('favorites')
        .where('userId', isEqualTo: uid)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  Stream<List<String>> watchFavoriteIds(String uid) {
    return _db
        .collection('favorites')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) =>
                    (document.data()['restaurantId'] as String?) ?? '',
              )
              .where((id) => id.isNotEmpty)
              .toList(),
        );
  }

  Future<void> setFavorite({
    required String uid,
    required String restaurantId,
    required bool favorite,
  }) async {
    final ref = _db.collection('favorites').doc('${uid}_$restaurantId');
    if (favorite) {
      await ref.set({
        'userId': uid,
        'restaurantId': restaurantId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.delete();
    }
  }

  Stream<Map<String, dynamic>> watchRating(String restaurantId) {
    return _db
        .collection('restaurants')
        .doc(restaurantId)
        .collection('ratings')
        .snapshots()
        .map((snapshot) {
          var sum = 0;
          for (final document in snapshot.docs) {
            final value = (document.data()['rating'] as num?)?.toInt() ?? 0;
            if (value >= 1 && value <= 5) sum += value;
          }
          final count = snapshot.docs.length;
          return {'average': count == 0 ? 0.0 : sum / count, 'count': count};
        });
  }

  Future<int?> getMyRating({
    required String uid,
    required String restaurantId,
  }) async {
    final snapshot = await _restaurants
        .doc(restaurantId)
        .collection('ratings')
        .doc(uid)
        .get();
    return (snapshot.data()?['rating'] as num?)?.toInt();
  }

  Future<void> setRating({
    required String uid,
    required String restaurantId,
    required int rating,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'Debe estar entre 1 y 5');
    }
    final reference = _restaurants
        .doc(restaurantId)
        .collection('ratings')
        .doc(uid);
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      transaction.set(reference, {
        'rating': rating,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> createNewRequestNotification({
    required String restaurantId,
    required String restaurantName,
    required String requesterUid,
  }) async {
    await _db.collection('notifications').add({
      'type': 'new_request',
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'requesterUid': requesterUid,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchNotifications() {
    return _db
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => {...document.data(), 'id': document.id})
              .toList(),
        );
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _db.collection('notifications').doc(notificationId).update({
      'read': true,
    });
  }
}
