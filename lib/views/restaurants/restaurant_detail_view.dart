import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/restaurant_view_model.dart';

class RestaurantDetailView extends StatelessWidget {
  const RestaurantDetailView({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RestaurantViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle')),
      body: FutureBuilder<Restaurant?>(
        future: viewModel.getRestaurant(restaurantId),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final restaurant = snapshot.data;
          if (restaurant == null) {
            return const Center(
              child: Text('No se encontró el establecimiento.'),
            );
          }
          final auth = context.watch<AuthViewModel>();
          final canDelete = auth.user?.uid == restaurant.createdBy;
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: restaurant.imageUrl.isNotEmpty
                      ? Image.network(restaurant.imageUrl, fit: BoxFit.cover)
                      : Container(
                          color: const Color(0xFFF1ECE7),
                          child: const Icon(
                            Icons.restaurant,
                            size: 72,
                            color: Color(0xFF9A6A54),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurant.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(restaurant.category),
                        avatar: const Icon(Icons.category_outlined),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.location_on_outlined),
                        title: const Text('Dirección'),
                        subtitle: Text(restaurant.address),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.map_outlined),
                        title: const Text('Coordenadas'),
                        subtitle: Text(
                          '${restaurant.latitude.toStringAsFixed(6)}, '
                          '${restaurant.longitude.toStringAsFixed(6)}',
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (restaurant.status == 'approved')
                        const Chip(
                          avatar: Icon(Icons.verified, size: 18),
                          label: Text('Aprobado por los administradores'),
                        )
                      else if (restaurant.status == 'pending')
                        const Chip(label: Text('Pendiente de revisión'))
                      else if (restaurant.status == 'rejected')
                        Chip(
                          label: Text(
                            restaurant.rejectionReason?.isNotEmpty == true
                                ? 'Rechazado: ${restaurant.rejectionReason}'
                                : 'Rechazado',
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'Descripción',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(restaurant.description),
                      if (canDelete) ...[
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () => context.push(
                            '/restaurant/${restaurant.id}/edit',
                            extra: restaurant,
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Actualizar información'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: viewModel.saving
                              ? null
                              : () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      title: const Text(
                                        'Eliminar establecimiento',
                                      ),
                                      content: const Text(
                                        'Esta acción no se puede deshacer.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(
                                            dialogContext,
                                            false,
                                          ),
                                          child: const Text('Cancelar'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.pop(
                                            dialogContext,
                                            true,
                                          ),
                                          child: const Text('Eliminar'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true) {
                                    final deleted = await viewModel.delete(
                                      restaurant.id,
                                    );
                                    if (deleted && context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Eliminar'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
