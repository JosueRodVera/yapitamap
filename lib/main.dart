import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/restaurant_repository.dart';
import 'router/app_router.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/restaurant_view_model.dart';
import 'viewmodels/theme_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    firebaseError = error;
  }

  final authRepository = AuthRepository(firebaseError: firebaseError);
  final restaurantRepository = RestaurantRepository();

  runApp(
    YapaMapApp(
      authRepository: authRepository,
      restaurantRepository: restaurantRepository,
      firebaseError: firebaseError,
    ),
  );
}

class YapaMapApp extends StatelessWidget {
  const YapaMapApp({
    super.key,
    required this.authRepository,
    required this.restaurantRepository,
    this.firebaseError,
  });

  final AuthRepository authRepository;
  final RestaurantRepository restaurantRepository;
  final Object? firebaseError;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel(authRepository)),
        ChangeNotifierProvider(
          create: (context) => RestaurantViewModel(
            restaurantRepository,
            context.read<AuthViewModel>(),
          ),
        ),
        ChangeNotifierProvider(create: (_) => ThemeViewModel()),
      ],
      child: Builder(
        builder: (context) {
          final router = AppRouter(
            authViewModel: context.read<AuthViewModel>(),
            firebaseError: firebaseError,
          ).router;
          final themeViewModel = context.watch<ThemeViewModel>();
          return MaterialApp.router(
            title: 'YapaMap',
            debugShowCheckedModeBanner: false,
            themeMode: themeViewModel.mode,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1565C0),
                brightness: Brightness.light,
              ),
              scaffoldBackgroundColor: const Color(0xFFF7FAFC),
              inputDecorationTheme: const InputDecorationTheme(
                border: OutlineInputBorder(),
              ),
              cardTheme: const CardThemeData(
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1565C0),
                brightness: Brightness.dark,
              ),
              inputDecorationTheme: const InputDecorationTheme(
                border: OutlineInputBorder(),
              ),
            ),
            routerConfig: router,
          );
        },
      ),
    );
  }
}
