import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/pg_card.dart';
import '../../widgets/quote_card.dart';
import '../../widgets/state_widgets.dart';
import 'pg_details_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pgs = context.read<PgProvider>();
      if (pgs.place == null) pgs.detectLocation();
    });
  }

  void _openDetails(String pgId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PgDetailsScreen(pgId: pgId)),
    );
  }

  Future<void> _toggleFavourite(String pgId) async {
    final fav = context.read<FavouriteProvider>();
    final wasFavourite = fav.isFavourite(pgId);
    final ok = await fav.toggleFavourite(pgId);
    if (!mounted) return;
    showAppSnackBar(
      context,
      ok
          ? (wasFavourite ? 'Removed from favourites' : 'Added to favourites')
          : (fav.error ?? 'Something went wrong'),
      isError: !ok,
    );
  }

  /// "Change Location": search any area or use the current location.
  /// The sheet closes first, then we do the work with its answer.
  Future<void> _showChangeLocation() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ChangeLocationSheet(),
    );

    if (!mounted || result == null) return;
    final pgs = context.read<PgProvider>();

    if (result == _ChangeLocationSheet.useCurrent) {
      pgs.detectLocation();
      return;
    }

    final ok = await pgs.changeLocation(result);
    if (!mounted) return;
    if (!ok) {
      showAppSnackBar(context, pgs.locationError ?? 'Place not found',
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pgs = context.watch<PgProvider>();
    final fav = context.watch<FavouriteProvider>();
    final user = context.watch<AuthProvider>().user;
    final textTheme = Theme.of(context).textTheme;

    final firstName = (user?.name ?? '').trim().split(' ').first;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        await pgs.refreshListening();
        await pgs.detectLocation();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          // ----------------------------------------------------- greeting
          Text(
            firstName.isEmpty ? 'Hello!' : 'Hi, $firstName',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),

          // -------------------------------------------- location + change
          InkWell(
            onTap: _showChangeLocation,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      pgs.locationLoading
                          ? 'Finding your location...'
                          : (pgs.place?.name ?? 'Location not set'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const Text(
                    'Change',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // --------------------------------------------------- daily quote
          const QuoteCard(),
          const SizedBox(height: 22),

          Text('PGs near you', style: textTheme.titleLarge),
          const SizedBox(height: 12),

          // ----------------------------------------------- content states
          ..._buildContent(pgs, fav),
        ],
      ),
    );
  }

  List<Widget> _buildContent(PgProvider pgs, FavouriteProvider fav) {
    // 1) Finding the location
    if (pgs.locationLoading && pgs.place == null) {
      return const [
        SizedBox(
          height: 280,
          child: LoadingView(message: 'Finding your location...'),
        ),
      ];
    }

    // 2) Location failed
    if (pgs.place == null) {
      return [
        SizedBox(
          height: 320,
          child: ErrorView(
            message: pgs.locationError ??
                'We could not find your location. Search a place instead.',
            onRetry: pgs.locationNeedsSettings
                ? pgs.openLocationSettings
                : pgs.detectLocation,
          ),
        ),
        OutlinedButton.icon(
          onPressed: _showChangeLocation,
          icon: const Icon(Icons.search),
          label: const Text('Search a place'),
        ),
      ];
    }

    // 3) Loading the PG list
    if (pgs.pgsLoading) {
      return const [
        SizedBox(height: 280, child: LoadingView(message: 'Loading PGs...')),
      ];
    }

    // 4) Could not load PGs
    if (pgs.pgsError != null) {
      return [
        SizedBox(
          height: 300,
          child: ErrorView(
            message: pgs.pgsError!,
            onRetry: pgs.refreshListening,
          ),
        ),
      ];
    }

    // 5) Nothing nearby
    final nearby = pgs.nearbyPgs;
    if (nearby.isEmpty) {
      return [
        SizedBox(
          height: 320,
          child: EmptyView(
            message: 'No PG hostels available in this location.',
            subMessage: 'Try searching another area.',
            actionLabel: 'Change Location',
            onAction: _showChangeLocation,
          ),
        ),
      ];
    }

    // 6) Nearby PGs
    return [
      for (final pg in nearby) ...[
        PgCard(
          pg: pg,
          distanceKm: pgs.distanceTo(pg),
          isFavourite: fav.isFavourite(pg.id),
          onFavourite: () => _toggleFavourite(pg.id),
          onTap: () => _openDetails(pg.id),
        ),
        const SizedBox(height: 16),
      ],
    ];
  }
}

/// The bottom sheet owns its own text box, so Flutter cleans it up safely
/// after the closing animation finishes.
class _ChangeLocationSheet extends StatefulWidget {
  static const String useCurrent = '__use_current_location__';

  const _ChangeLocationSheet();

  @override
  State<_ChangeLocationSheet> createState() => _ChangeLocationSheetState();
}

class _ChangeLocationSheetState extends State<_ChangeLocationSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    Navigator.of(context).pop(query);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Change location',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text('Search an area to see PGs there.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'e.g. Pallavaram, Chennai',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _search,
            child: const Text('Search'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.of(context).pop(_ChangeLocationSheet.useCurrent),
            icon: const Icon(Icons.my_location),
            label: const Text('Use my current location'),
          ),
        ],
      ),
    );
  }
}