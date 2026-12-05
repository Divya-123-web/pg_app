import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:pg_app/screens/common/splash_screen.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'core/constants.dart';
import 'providers/auth_provider.dart';
import 'providers/favourite_provider.dart';
import 'providers/pg_provider.dart';
import 'services/notification_service.dart';

/// Lets us open screens from outside widgets (e.g. a tapped notification).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Uses android/app/google-services.json
  await Firebase.initializeApp();

  // Notifications must never stop the app from starting.
  try {
    await NotificationService.instance.init();
    await NotificationService.instance.scheduleDailyQuotes();
  } catch (e) {
    debugPrint('Notification setup failed: $e');
  }

  runApp(const PgApp());
}

class PgApp extends StatelessWidget {
  const PgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PgProvider()),
        ChangeNotifierProvider(create: (_) => FavouriteProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: AppTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}