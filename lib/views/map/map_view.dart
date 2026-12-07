import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/restaurant_view_model.dart';

class MapView extends StatelessWidget {
  const MapView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RestaurantViewModel>();
    if (viewModel.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.error != null) {
      return Center(child: Text(viewModel.error!));
    }

    final restaurants = viewModel.restaurants
        .where(
          (restaurant) =>
              restaurant.latitude.abs() <= 90 &&
              restaurant.longitude.abs() <= 180 &&
              (restaurant.latitude != 0 || restaurant.longitude != 0),
        )
        .toList();
    final center = restaurants.isEmpty
        ? const LatLng(-16.398, -71.535)
        : LatLng(restaurants.first.latitude, restaurants.first.longitude);

    return FlutterMap(
      options: MapOptions(initialCenter: center, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.yapitamap.yapitamap',
        ),
        MarkerLayer(
          markers: [
            for (final restaurant in restaurants)
              Marker(
                point: LatLng(restaurant.latitude, restaurant.longitude),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => context.push('/restaurant/${restaurant.id}'),
                  child: const Icon(
                    Icons.location_on,
                    size: 44,
                    color: Color(0xFFE76F51),
                  ),
                ),
              ),
          ],
        ),
        ExpandableAttributionLayer(
          adjacentPersistentChild: Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 11),
          ),
          expandedBuilder: (context) => Text('OpenStreetMap'),
        ),
      ],
    );
  }
}
