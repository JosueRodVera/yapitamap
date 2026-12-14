import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/restaurant_view_model.dart';

class RestaurantDetailView extends StatefulWidget {
  const RestaurantDetailView({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<RestaurantDetailView> createState() => _RestaurantDetailViewState();
}

class _RestaurantDetailViewState extends State<RestaurantDetailView> {
  int _myRating = 0;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RestaurantViewModel>();
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          if (auth.user != null)
            StreamBuilder<bool>(
              stream: viewModel.watchFavorite(
                uid: auth.user!.uid,
                restaurantId: widget.restaurantId,
              ),
              builder: (context, snapshot) {
                final favorite = snapshot.data ?? false;
                return IconButton(
                  tooltip: favorite
                      ? 'Quitar de favoritos'
                      : 'Agregar a favoritos',
                  onPressed: () async {
                    final updated = await viewModel.setFavorite(
                      uid: auth.user!.uid,
                      restaurantId: widget.restaurantId,
                      favorite: !favorite,
                    );
                    if (!updated && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            viewModel.accountError ??
                                'No fue posible actualizar el favorito.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    favorite ? Icons.favorite : Icons.favorite_border,
                    color: favorite ? const Color(0xFFD32F2F) : null,
                  ),
                );
              },
            ),
        ],
      ),
      body: FutureBuilder<Restaurant?>(
        future: viewModel.getRestaurant(widget.restaurantId),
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
                if (restaurant.imageUrls.isNotEmpty)
                  SizedBox(
                    height: 260,
                    child: PageView.builder(
                      itemCount: restaurant.imageUrls.length,
                      itemBuilder: (context, index) => Image.network(
                        restaurant.imageUrls[index],
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Color(0xFFEFF3F7)),
                      ),
                    ),
                  )
                else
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
                      const SizedBox(height: 16),
                      StreamBuilder<Map<String, dynamic>>(
                        stream: viewModel.watchRating(widget.restaurantId),
                        builder: (context, ratingSnapshot) {
                          final rating = ratingSnapshot.data;
                          final average =
                              (rating?['average'] as num?)?.toDouble() ?? 0;
                          final count =
                              (rating?['count'] as num?)?.toInt() ?? 0;
                          if (_myRating == 0 && auth.user != null) {
                            viewModel
                                .getMyRating(
                                  uid: auth.user!.uid,
                                  restaurantId: widget.restaurantId,
                                )
                                .then((value) {
                                  if (value != null &&
                                      value != _myRating &&
                                      mounted) {
                                    setState(() => _myRating = value);
                                  }
                                });
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Puntuación',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Row(
                                children: [
                                  Text(
                                    average.toStringAsFixed(1),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                  const SizedBox(width: 8),
                                  Text('$count valoración(es)'),
                                ],
                              ),
                              if (auth.user != null)
                                Row(
                                  children: List.generate(5, (index) {
                                    final value = index + 1;
                                    return IconButton(
                                      tooltip: '$value estrellas',
                                      onPressed: () async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        final saved = await viewModel.setRating(
                                          uid: auth.user!.uid,
                                          restaurantId: widget.restaurantId,
                                          rating: value,
                                        );
                                        if (!mounted) return;
                                        if (saved) {
                                          setState(() => _myRating = value);
                                        } else {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                viewModel.accountError ?? 'No fue posible guardar la puntuación.',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        value <= _myRating
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: const Color(0xFFFBC02D),
                                      ),
                                    );
                                  }),
                                ),
                            ],
                          );
                        },
                      ),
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
