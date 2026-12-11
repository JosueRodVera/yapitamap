import 'package:cloud_firestore/cloud_firestore.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    required this.createdBy,
    required this.createdAt,
    this.status = 'pending',
    this.imageUrls = const [],
    this.imagePublicIds = const [],
    this.reviewedBy,
    this.reviewedAt,
    this.rejectionReason,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final String address;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final List<String> imageUrls;
  final List<String> imagePublicIds;
  final String createdBy;
  final DateTime createdAt;
  final String status;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? rejectionReason;

  factory Restaurant.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    GeoPoint? location;
    final rawLocation = data['location'];
    if (rawLocation is GeoPoint) location = rawLocation;

    final latitude =
        location?.latitude.toDouble() ??
        (data['latitude'] as num?)?.toDouble() ??
        0;
    final longitude =
        location?.longitude.toDouble() ??
        (data['longitude'] as num?)?.toDouble() ??
        0;

    final imageUrls = (data['imageUrls'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList();
    final legacyImage = (data['imageUrl'] as String?) ?? '';
    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : rawCreatedAt is String
        ? DateTime.tryParse(rawCreatedAt) ?? DateTime.now()
        : DateTime.now();
    final rawStatus = (data['status'] as String?)?.trim().toLowerCase();
    final status = switch (rawStatus) {
      'pending' => 'pending',
      'rejected' => 'rejected',
      'approved' => 'approved',
      _ => 'approved',
    };

    return Restaurant(
      id: snapshot.id,
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      category: (data['category'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      latitude: latitude,
      longitude: longitude,
      imageUrl: legacyImage.isNotEmpty
          ? legacyImage
          : (imageUrls.isNotEmpty ? imageUrls.first : ''),
      imageUrls: imageUrls,
      imagePublicIds: (data['imagePublicIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: createdAt,
      status: status,
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      rejectionReason: data['rejectionReason'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'description': description,
    'category': category,
    'address': address,
    'location': GeoPoint(latitude, longitude),
    'latitude': latitude,
    'longitude': longitude,
    'imageUrl': imageUrl,
    'imageUrls': imageUrls,
    'imagePublicIds': imagePublicIds,
    'createdBy': createdBy,
    'status': status,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': FieldValue.serverTimestamp(),
    if (reviewedBy != null) 'reviewedBy': reviewedBy,
    if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
    if (rejectionReason != null) 'rejectionReason': rejectionReason,
  };

  Restaurant copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    String? address,
    double? latitude,
    double? longitude,
    String? imageUrl,
    List<String>? imageUrls,
    List<String>? imagePublicIds,
    String? createdBy,
    DateTime? createdAt,
    String? status,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? rejectionReason,
  }) {
    return Restaurant(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      imagePublicIds: imagePublicIds ?? this.imagePublicIds,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}
