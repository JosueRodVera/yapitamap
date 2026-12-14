import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/restaurant_view_model.dart';

class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurantView = context.watch<RestaurantViewModel>();
    final auth = context.watch<AuthViewModel>();
    if (!auth.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Acceso restringido a administradores.')),
      );
    }
    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            children: [
              const DrawerHeader(
                child: Text(
                  'YapaMap Administración',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: const Text('Dashboard'),
                onTap: () {
                  Navigator.pop(context);
                  _tabs.animateTo(0);
                },
              ),
              const ListTile(
                leading: Icon(Icons.pending_actions),
                title: Text('Solicitudes pendientes'),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notificaciones'),
                onTap: () {
                  Navigator.pop(context);
                  _tabs.animateTo(3);
                },
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: const Text('Administración'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Pendientes'),
            Tab(text: 'Aprobados'),
            Tab(text: 'Rechazados'),
            Tab(text: 'Notificaciones'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _RequestList(status: 'pending', viewModel: restaurantView),
          _RequestList(status: 'approved', viewModel: restaurantView),
          _RequestList(status: 'rejected', viewModel: restaurantView),
          _NotificationsList(viewModel: restaurantView),
        ],
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({required this.status, required this.viewModel});

  final String status;
  final RestaurantViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (viewModel.adminError != null) {
      return Center(child: Text(viewModel.adminError!));
    }
    final items = viewModel.allRestaurants
        .where((restaurant) => restaurant.status == status)
        .toList();
    if (items.isEmpty) {
      return const Center(child: Text('No hay solicitudes en este estado.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) =>
          _RequestCard(restaurant: items[index], viewModel: viewModel),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.restaurant, required this.viewModel});

  final Restaurant restaurant;
  final RestaurantViewModel viewModel;

  Future<void> _reject(BuildContext context) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Motivo del rechazo'),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Explica qué debe corregirse',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, reasonController.text),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    final auth = context.read<AuthViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final rejected = await viewModel.reject(
      restaurant.id,
      auth.user?.uid ?? '',
      reason,
    );
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          rejected
              ? 'Establecimiento rechazado.'
              : viewModel.reviewError ?? 'No fue posible rechazarlo.',
        ),
      ),
    );
  }

  Future<void> _approve(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final approved = await viewModel.approve(
      restaurant.id,
      auth.user?.uid ?? '',
    );
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          approved
              ? 'Establecimiento aprobado.'
              : viewModel.reviewError ?? 'No fue posible aprobarlo.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (restaurant.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 16 / 7,
                  child: Image.network(restaurant.imageUrl, fit: BoxFit.cover),
                ),
              ),
            if (restaurant.imageUrl.isNotEmpty) const SizedBox(height: 10),
            Text(
              restaurant.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('${restaurant.category} · ${restaurant.address}'),
            const SizedBox(height: 6),
            Text(
              'Registrado por: ${restaurant.createdBy.isEmpty ? 'UID no disponible' : restaurant.createdBy}',
            ),
            Text(
              'Ubicación: ${restaurant.latitude.toStringAsFixed(6)}, '
              '${restaurant.longitude.toStringAsFixed(6)}',
            ),
            if (restaurant.rejectionReason?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                'Motivo: ${restaurant.rejectionReason}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (restaurant.status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _reject(context),
                      child: const Text('Rechazar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _approve(context),
                      child: const Text('Aprobar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationsList extends StatelessWidget {
  const _NotificationsList({required this.viewModel});

  final RestaurantViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: viewModel.watchNotifications(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final notifications = snapshot.data ?? const [];
        if (notifications.isEmpty) {
          return const Center(child: Text('No hay notificaciones.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notification = notifications[index];
            final read = notification['read'] == true;
            final restaurantId =
                (notification['restaurantId'] as String?) ?? '';
            return Card(
              child: ListTile(
                leading: Icon(
                  read ? Icons.notifications_none : Icons.notifications_active,
                  color: read ? null : const Color(0xFFFBC02D),
                ),
                title: Text(
                  'Nueva solicitud: '
                  '${(notification['restaurantName'] as String?) ?? ''}',
                ),
                subtitle: Text(
                  'Solicitante: '
                  '${(notification['requesterUid'] as String?) ?? ''}',
                ),
                trailing: read
                    ? null
                    : TextButton(
                        onPressed: () => viewModel.markNotificationRead(
                          notification['id'] as String,
                        ),
                        child: const Text('Marcar leída'),
                      ),
                onTap: restaurantId.isEmpty
                    ? null
                    : () {
                        viewModel.markNotificationRead(
                          notification['id'] as String,
                        );
                      },
              ),
            );
          },
        );
      },
    );
  }
}
