import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../main.dart' show navigatorKey;
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/notification_service.dart';
import 'all_pg_screen.dart';
import 'favourites_screen.dart';
import 'pg_details_screen.dart';
import 'user_home_screen.dart';
import 'user_profile_screen.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  int _index = 0;

  static const _titles = ['Home', 'All PG', 'Favourites', 'Profile'];

  @override
  void initState() {
    super.initState();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    final pgs = context.read<PgProvider>();
    final fav = context.read<FavouriteProvider>();

    pgs.startListening();
    if (uid != null) fav.start(uid);

    final notifications = NotificationService.instance;

    // Tapping a "new PG" notification opens that PG.
    notifications.setPgTapHandler((String pgId) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => PgDetailsScreen(pgId: pgId)),
      );
    });

    // Ask permission and schedule the 8 AM daily quotes.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await notifications.requestPermissions();
        await notifications.scheduleDailyQuotes();
      } catch (e) {
        debugPrint('Notification setup failed: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [
            UserHomeScreen(),
            AllPgScreen(),
            FavouritesScreen(),
            UserProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment),
            label: 'All PG',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favourites',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}