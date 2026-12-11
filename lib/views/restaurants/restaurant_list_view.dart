import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/restaurant_view_model.dart';
import '../../viewmodels/auth_view_model.dart';

class RestaurantListView extends StatefulWidget {
  const RestaurantListView({super.key});

  @override
  State<RestaurantListView> createState() => _RestaurantListViewState();
}

class _RestaurantListViewState extends State<RestaurantListView> {
  final _searchController = TextEditingController();
  bool _favoritesOnly = false;
  String _uid = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthViewModel>();
    final uid = auth.user?.uid ?? '';
    if (uid != _uid) {
      _uid = uid;
      if (uid.isNotEmpty) {
        context.read<RestaurantViewModel>().startFavoritesStream(uid);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = context.watch<RestaurantViewModel>();
    if (restaurants.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (restaurants.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(restaurants.error!, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    final query = _searchController.text.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    var filtered = restaurants.restaurants.where((restaurant) {
      final searchable =
          '${restaurant.name} ${restaurant.category} '
                  '${restaurant.address} ${restaurant.description}'
              .toLowerCase();
      final matchesSearch = query.isEmpty || searchable.contains(query);
      final matchesFavorite =
          !_favoritesOnly || restaurants.favoriteIds.contains(restaurant.id);
      return matchesSearch && matchesFavorite;
    }).toList();
    if (restaurants.restaurants.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.restaurant_menu, size: 56),
              SizedBox(height: 12),
              Text('Aún no hay establecimientos'),
              Text(
                'Usa el botón Registrar para agregar el primero.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Buscar por nombre, categoría, dirección...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Todos')),
            ButtonSegment(value: true, label: Text('Favoritos')),
          ],
          selected: {_favoritesOnly},
          onSelectionChanged: (values) =>
              setState(() => _favoritesOnly = values.first),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('No existen coincidencias con tu búsqueda.'),
                )
              : RefreshIndicator(
                  onRefresh: () async {},
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) =>
                        _RestaurantCard(filtered[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard(this.restaurant);

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/restaurant/${restaurant.id}'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: restaurant.imageUrl.isNotEmpty
                  ? Image.network(
                      restaurant.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, error, stackTrace) =>
                          const ColoredBox(color: Color(0xFFF1ECE7)),
                    )
                  : Container(
                      color: const Color(0xFFF1ECE7),
                      child: const Icon(
                        Icons.restaurant,
                        size: 42,
                        color: Color(0xFF9A6A54),
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Chip(
                      label: Text(restaurant.category),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(height: 4),
                    if (restaurant.status == 'approved')
                      const Row(
                        children: [
                          Icon(
                            Icons.verified,
                            size: 16,
                            color: Color(0xFF2E7D32),
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Aprobado por los administradores',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Text(
                      restaurant.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 44, right: 8),
              child: Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}
