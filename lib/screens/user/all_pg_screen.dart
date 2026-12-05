import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/pg_model.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/pg_card.dart';
import '../../widgets/state_widgets.dart';
import 'pg_details_screen.dart';

class AllPgScreen extends StatefulWidget {
  const AllPgScreen({super.key});

  @override
  State<AllPgScreen> createState() => _AllPgScreenState();
}

class _AllPgScreenState extends State<AllPgScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: context.read<PgProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _activeFilterCount(PgFilters f) {
    var count = 0;
    if (f.genderType != null) count++;
    if (f.roomType != null) count++;
    if (f.food != null) count++;
    if (f.sharing != null) count++;
    if (f.isRentActive) count++;
    return count;
  }

  Future<void> _toggleFavourite(String pgId) async {
    final fav = context.read<FavouriteProvider>();
    final was = fav.isFavourite(pgId);
    final ok = await fav.toggleFavourite(pgId);
    if (!mounted) return;
    showAppSnackBar(
      context,
      ok
          ? (was ? 'Removed from favourites' : 'Added to favourites')
          : (fav.error ?? 'Something went wrong'),
      isError: !ok,
    );
  }

  void _openFilters() {
    final pgs = context.read<PgProvider>();
    final current = pgs.filters;

    String? gender = current.genderType;
    String? room = current.roomType;
    String? food = current.food;
    int? sharing = current.sharing;
    RangeValues rent = current.rent;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Widget section<T>(
              String title,
              List<T> options,
              T? selected,
              String Function(T) labelOf,
              ValueChanged<T?> onChanged,
            ) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options
                        .map(
                          (o) => ChoiceChip(
                            label: Text(labelOf(o)),
                            selected: selected == o,
                            selectedColor:
                                AppColors.primary.withValues(alpha: 0.18),
                            // Tap again to un-select.
                            onSelected: (isOn) => setSheetState(
                              () => onChanged(isOn ? o : null),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                ],
              );
            }

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.88,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Filters',
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        TextButton(
                          onPressed: () => setSheetState(() {
                            gender = null;
                            room = null;
                            food = null;
                            sharing = null;
                            rent = PgFilters.defaultRent;
                          }),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          section<String>(
                            'Gender',
                            AppConstants.pgGenderTypes,
                            gender,
                            (s) => s,
                            (v) => gender = v,
                          ),
                          section<String>(
                            'AC / Non-AC',
                            AppConstants.roomTypes,
                            room,
                            (s) => s,
                            (v) => room = v,
                          ),
                          section<String>(
                            'Food',
                            AppConstants.foodOptions,
                            food,
                            (s) => s,
                            (v) => food = v,
                          ),
                          section<int>(
                            'Sharing Type',
                            AppConstants.sharingOptions,
                            sharing,
                            (n) => '$n Sharing',
                            (v) => sharing = v,
                          ),
                          Text('Rent Range (per month)',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Rs. ${rent.start.round()} - Rs. ${rent.end.round()}',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          RangeSlider(
                            values: rent,
                            min: AppConstants.rentFilterMin,
                            max: AppConstants.rentFilterMax,
                            divisions: 29,
                            activeColor: AppColors.primary,
                            labels: RangeLabels(
                              'Rs. ${rent.start.round()}',
                              'Rs. ${rent.end.round()}',
                            ),
                            onChanged: (v) => setSheetState(() => rent = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: ElevatedButton(
                      onPressed: () {
                        pgs.setFilters(PgFilters(
                          genderType: gender,
                          roomType: room,
                          food: food,
                          sharing: sharing,
                          rent: rent,
                        ));
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pgs = context.watch<PgProvider>();
    final fav = context.watch<FavouriteProvider>();
    final filtered = pgs.filteredPgs;
    final activeCount = _activeFilterCount(pgs.filters);

    return Column(
      children: [
        // ------------------------------------------------ search + filter
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('All PGs',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onChanged: pgs.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Search by name, area or address',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  pgs.setSearchQuery('');
                                  setState(() {});
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Badge(
                    isLabelVisible: activeCount > 0,
                    label: Text('$activeCount'),
                    backgroundColor: AppColors.accent,
                    child: Material(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _openFilters,
                        child: const Padding(
                          padding: EdgeInsets.all(15),
                          child: Icon(Icons.tune_rounded, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ------------------------------------------------------- results
        Expanded(child: _buildResults(pgs, fav, filtered)),
      ],
    );
  }

  Widget _buildResults(
    PgProvider pgs,
    FavouriteProvider fav,
    List<PgModel> filtered,
  ) {
    if (pgs.pgsLoading) {
      return const LoadingView(message: 'Loading PGs...');
    }
    if (pgs.pgsError != null) {
      return ErrorView(message: pgs.pgsError!, onRetry: pgs.refreshListening);
    }
    if (pgs.allPgs.isEmpty) {
      return const EmptyView(
        message: 'No PG hostels listed yet.',
        subMessage: 'Please check back soon.',
      );
    }
    if (filtered.isEmpty) {
      return EmptyView(
        icon: Icons.search_off_rounded,
        message: 'No PGs match your search.',
        subMessage: 'Try changing or clearing the filters.',
        actionLabel: 'Clear filters',
        onAction: () {
          _search.clear();
          pgs.clearFilters();
          setState(() {});
        },
      );
    }

    final count = filtered.length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: pgs.refreshListening,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: count + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text(
              '$count PG${count == 1 ? '' : 's'} found',
              style: Theme.of(context).textTheme.bodySmall,
            );
          }
          final pg = filtered[i - 1];
          return PgCard(
            pg: pg,
            isFavourite: fav.isFavourite(pg.id),
            onFavourite: () => _toggleFavourite(pg.id),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PgDetailsScreen(pgId: pg.id),
              ),
            ),
          );
        },
      ),
    );
  }
}