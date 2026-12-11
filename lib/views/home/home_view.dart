import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/theme_view_model.dart';
import '../restaurants/restaurant_list_view.dart';
import '../map/map_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.selectedIndex});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final destinations = const [
      _NavigationDestination(
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        label: 'Establecimientos',
      ),
      _NavigationDestination(
        icon: Icons.map_outlined,
        selectedIcon: Icons.map,
        label: 'Mapa',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(selectedIndex == 0 ? 'YapaMap' : 'Mapa'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') auth.signOut();
              if (value == 'admin') context.push('/admin');
              if (value == 'theme') {
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => SimpleDialog(
                    title: const Text('Tema de YapaMap'),
                    children: [
                      SimpleDialogOption(
                        onPressed: () {
                          dialogContext.read<ThemeViewModel>().setMode(
                            ThemeMode.system,
                          );
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Seguir tema del sistema'),
                      ),
                      SimpleDialogOption(
                        onPressed: () {
                          dialogContext.read<ThemeViewModel>().setMode(
                            ThemeMode.light,
                          );
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Modo claro'),
                      ),
                      SimpleDialogOption(
                        onPressed: () {
                          dialogContext.read<ThemeViewModel>().setMode(
                            ThemeMode.dark,
                          );
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Modo oscuro'),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'account',
                enabled: false,
                child: Text(auth.user?.email ?? ''),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout),
                    const SizedBox(width: 8),
                    const Text('Cerrar sesión'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'theme',
                child: const Row(
                  children: [
                    Icon(Icons.brightness_6_outlined),
                    SizedBox(width: 8),
                    Text('Tema'),
                  ],
                ),
              ),
              if (auth.isAdmin)
                PopupMenuItem<String>(
                  value: 'admin',
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings),
                      SizedBox(width: 8),
                      Text('Panel de administración'),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: selectedIndex == 0 ? const RestaurantListView() : const MapView(),
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/restaurant/new'),
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Registrar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        destinations: destinations
            .map(
              (destination) => NavigationDestination(
                icon: Icon(destination.icon),
                selectedIcon: Icon(destination.selectedIcon),
                label: destination.label,
              ),
            )
            .toList(),
        onDestinationSelected: (index) =>
            context.go(index == 0 ? '/restaurants' : '/map'),
      ),
    );
  }
}

class _NavigationDestination {
  const _NavigationDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
