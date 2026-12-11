import 'package:flutter_test/flutter_test.dart';

import 'package:yapitamap/models/restaurant.dart';
import 'package:yapitamap/services/cloudinary_service.dart';

void main() {
  test('Restaurant serializes the required Firestore fields', () {
    final restaurant = Restaurant(
      id: 'test-id',
      name: 'La Buena Mesa',
      description: 'Comida local',
      category: 'Restaurante',
      address: 'Centro',
      latitude: -16.398,
      longitude: -71.535,
      imageUrl: '',
      createdBy: 'user-id',
      createdAt: DateTime(2026, 1, 1),
    );

    final data = restaurant.toFirestore();

    expect(data['name'], 'La Buena Mesa');
    expect(data['description'], 'Comida local');
    expect(data['category'], 'Restaurante');
    expect(data['address'], 'Centro');
    expect(data['latitude'], -16.398);
    expect(data['longitude'], -71.535);
    expect(data['location'].latitude, -16.398);
    expect(data['location'].longitude, -71.535);
    expect(data['imageUrl'], '');
    expect(data['createdBy'], 'user-id');
    expect(data.containsKey('createdAt'), isTrue);
  });

  test('Cloudinary configuration uses the YapaMap preset', () {
    expect(CloudinaryService().isConfigured, isTrue);
  });
}
