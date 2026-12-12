import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/places_provider.dart';
import 'providers/timer_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/main_nav_screen.dart';
import 'screens/splash_screen.dart';
import 'services/firestore_service.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirestoreService.enableOfflinePersistence();

  runApp(const FocusPulseApp());
}

class FocusPulseApp extends StatelessWidget {
  const FocusPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => TimerProvider()),
        ChangeNotifierProvider(create: (_) => PlacesProvider()),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: AppConstants.appName,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: auth.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 60),
            home: const _AppGate(),
          );
        },
      ),
    );
  }
}

class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  bool _splashCompleted = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!_splashCompleted || !auth.isInitialized) {
      return SplashScreen(
        onReady: () {
          if (mounted) {
            setState(() => _splashCompleted = true);
          }
        },
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: auth.isAuthenticated
          ? const MainNavScreen(key: ValueKey('main_nav'))
          : const AuthScreen(key: ValueKey('auth_screen')),
    );
  }
}
