import 'package:go_router/go_router.dart';

import '../viewmodels/auth_view_model.dart';
import '../views/auth/login_view.dart';
import '../views/auth/register_view.dart';
import '../views/home/home_view.dart';
import '../views/restaurants/restaurant_form_view.dart';
import '../views/restaurants/restaurant_detail_view.dart';
import '../models/restaurant.dart';
import '../views/setup/firebase_setup_view.dart';
import '../views/admin/admin_view.dart';

class AppRouter {
  AppRouter({required this.authViewModel, this.firebaseError});

  final AuthViewModel authViewModel;
  final Object? firebaseError;

  late final GoRouter router = GoRouter(
    initialLocation: firebaseError != null ? '/setup' : '/restaurants',
    refreshListenable: authViewModel,
    redirect: (context, state) {
      if (firebaseError != null) {
        return state.uri.path == '/setup' ? null : '/setup';
      }
      final location = state.uri.path;
      final authenticated = authViewModel.isAuthenticated;
      final initialized = authViewModel.initialized;

      if (!initialized) {
        return location == '/login' || location == '/register'
            ? null
            : '/login';
      }
      if (!authenticated && location != '/login' && location != '/register') {
        return '/login';
      }
      if (authenticated && (location == '/login' || location == '/register')) {
        return '/restaurants';
      }
      if (location == '/admin' && !authViewModel.isAdmin) {
        return '/restaurants';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/setup',
        builder: (context, state) => FirebaseSetupView(error: firebaseError),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginView()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterView(),
      ),
      GoRoute(
        path: '/restaurants',
        builder: (context, state) => const HomeView(selectedIndex: 0),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) => const HomeView(selectedIndex: 1),
      ),
      GoRoute(
        path: '/restaurant/new',
        builder: (context, state) => const RestaurantFormView(),
      ),
      GoRoute(
        path: '/restaurant/:id/edit',
        builder: (context, state) =>
            RestaurantFormView(restaurant: state.extra as Restaurant?),
      ),
      GoRoute(
        path: '/restaurant/:id',
        builder: (context, state) =>
            RestaurantDetailView(restaurantId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/admin', builder: (context, state) => const AdminView()),
    ],
  );
}
