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
        ? const LatLng(-17.3935, -66.1570)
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
                width: 180,
                height: 70,
                child: GestureDetector(
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (sheetContext) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (restaurant.imageUrl.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AspectRatio(
                                aspectRatio: 16 / 7,
                                child: Image.network(
                                  restaurant.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const ColoredBox(
                                    color: Color(0xFFEFF3F7),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Text(
                            restaurant.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${restaurant.category} · ${restaurant.address}',
                          ),
                          if (restaurant.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              restaurant.description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                context.push('/restaurant/${restaurant.id}');
                              },
                              icon: const Icon(Icons.info_outline),
                              label: const Text('Consultar detalles'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 176),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF1565C0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          restaurant.name,
                          maxLines: 2,
                          overflow: TextOverflow.visible,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF263238),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.location_on,
                        size: 34,
                        color: Color(0xFFE76F51),
                      ),
                    ],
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
