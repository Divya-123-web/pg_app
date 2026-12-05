import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/pg_card.dart';
import '../../widgets/state_widgets.dart';
import 'compare_screen.dart';
import 'pg_details_screen.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  Future<void> _remove(BuildContext context, String pgId) async {
    final fav = context.read<FavouriteProvider>();
    final ok = await fav.toggleFavourite(pgId);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      ok ? 'Removed from favourites' : (fav.error ?? 'Something went wrong'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pgs = context.watch<PgProvider>();
    final fav = context.watch<FavouriteProvider>();

    // Only PGs that are currently favourited.
    final favPgs = pgs.allPgs.where((p) => fav.isFavourite(p.id)).toList();
    final selectedCount = favPgs.where((p) => fav.isInCompare(p.id)).length;

    Widget body;
    if (pgs.pgsLoading) {
      body = const LoadingView(message: 'Loading favourites...');
    } else if (pgs.pgsError != null) {
      body = ErrorView(message: pgs.pgsError!, onRetry: pgs.refreshListening);
    } else if (favPgs.isEmpty) {
      body = const EmptyView(
        icon: Icons.favorite_border_rounded,
        message: 'No favourites yet.',
        subMessage: 'Tap the heart on any PG to save it here.',
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: favPgs.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text(
              favPgs.length >= 2
                  ? 'Select 2 or more PGs, then tap Compare.'
                  : 'Add at least 2 favourites to compare PGs.',
              style: Theme.of(context).textTheme.bodySmall,
            );
          }
          final pg = favPgs[i - 1];
          return PgCard(
            pg: pg,
            isFavourite: true,
            onFavourite: () => _remove(context, pg.id),
            showCompare: favPgs.length >= 2,
            compareSelected: fav.isInCompare(pg.id),
            onCompare: () => fav.toggleCompare(pg.id),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PgDetailsScreen(pgId: pg.id),
              ),
            ),
          );
        },
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Favourites',
                    style: Theme.of(context).textTheme.headlineMedium),
              ),
              if (selectedCount > 0)
                TextButton(
                  onPressed: fav.clearCompare,
                  child: const Text('Clear'),
                ),
            ],
          ),
        ),
        Expanded(child: body),
        if (favPgs.length >= 2)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.compare_arrows_rounded),
                  label: Text(selectedCount < 2
                      ? 'Compare ($selectedCount selected)'
                      : 'Compare $selectedCount PGs'),
                  onPressed: selectedCount < 2
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CompareScreen(),
                            ),
                          ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}