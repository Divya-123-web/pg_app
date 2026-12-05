import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/pg_provider.dart';
import '../../services/notification_service.dart';
import '../../services/widget_service.dart';
import '../../widgets/state_widgets.dart';
import 'owner_home_screen.dart';
import 'owner_profile_screen.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _index = 0;

  static const _titles = ['My PG', 'Favourites', 'Profile'];

  @override
  void initState() {
    super.initState();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<PgProvider>().listenOwnerPg(uid);
    }

    // Ask permission, schedule the 8 AM daily quote notification,
    // and show today's quote on the home-screen widget.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final notifications = NotificationService.instance;
        await notifications.requestPermissions();
        await notifications.scheduleDailyQuotes();
        await WidgetService().refresh();
      } catch (e) {
        debugPrint('Startup setup failed: $e');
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
            OwnerHomeScreen(),
            _OwnerFavouritesTab(),
            OwnerProfileScreen(),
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

/// Shows ONLY how many users favourited the owner's PG.
/// No names, phone numbers or any personal information.
class _OwnerFavouritesTab extends StatelessWidget {
  const _OwnerFavouritesTab();

  @override
  Widget build(BuildContext context) {
    final pgs = context.watch<PgProvider>();
    final pg = pgs.ownerPg;

    if (pgs.ownerLoading) {
      return const LoadingView(message: 'Loading...');
    }
    if (pg == null) {
      return const EmptyView(
        icon: Icons.favorite_border_rounded,
        message: 'No PG listed yet.',
        subMessage: 'Add your PG to start getting favourites.',
      );
    }

    final count = pg.favCount < 0 ? 0 : pg.favCount;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.favorite,
                  size: 56, color: AppColors.error),
            ),
            const SizedBox(height: 20),
            Text(
              '$count',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              count == 1
                  ? 'user has added your PG to favourites'
                  : 'users have added your PG to favourites',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 14),
            Text(
              pg.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}