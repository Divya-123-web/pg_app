import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pg_app/models/pg_model.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_theme.dart';
import '../../models/pg_model.dart';
import '../../models/review_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/state_widgets.dart';
import 'compare_screen.dart';

class PgDetailsScreen extends StatefulWidget {
  final String pgId;
  const PgDetailsScreen({super.key, required this.pgId});

  @override
  State<PgDetailsScreen> createState() => _PgDetailsScreenState();
}

class _PgDetailsScreenState extends State<PgDetailsScreen> {
  final PageController _pageController = PageController();
  int _photoIndex = 0;

  PgModel? _fetched; // used when the PG is not in the live list yet
  bool _fetching = false;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (context.read<PgProvider>().findById(widget.pgId) != null) return;
      setState(() => _fetching = true);
      try {
        final pg = await FirestoreService().getPg(widget.pgId);
        if (!mounted) return;
        setState(() {
          _fetched = pg;
          _notFound = pg == null;
          _fetching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _notFound = true;
          _fetching = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- actions

  Future<void> _call(String number) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok && mounted) {
      showAppSnackBar(context, 'Could not open the phone app.', isError: true);
    }
  }

  Future<void> _openMaps(PgModel pg) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${pg.lat},${pg.lng}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      showAppSnackBar(context, 'Could not open maps.', isError: true);
    }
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

  void _toggleCompare(String pgId) {
    final fav = context.read<FavouriteProvider>();
    final wasIn = fav.isInCompare(pgId);
    final ok = fav.toggleCompare(pgId);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (!ok) {
      showAppSnackBar(
        context,
        'You can compare up to ${FavouriteProvider.maxCompare} PGs.',
        isError: true,
      );
      return;
    }
    if (wasIn) {
      showAppSnackBar(context, 'Removed from compare');
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(fav.canCompare
            ? '${fav.compareIds.length} PGs selected'
            : 'Added. Select one more PG to compare.'),
        action: fav.canCompare
            ? SnackBarAction(
                label: 'COMPARE',
                textColor: Colors.white,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CompareScreen()),
                ),
              )
            : null,
      ),
    );
  }

  Future<void> _showReviewSheet(PgModel pg) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    final fav = context.read<FavouriteProvider>();

    final existing = await fav.myReview(pg.id, user.uid);
    if (!mounted) return;

    double rating = existing?.rating ?? 0;
    final commentController = TextEditingController(text: existing?.comment);
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(existing == null ? 'Rate this PG' : 'Update your review',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  Row(
                    children: List.generate(5, (i) {
                      return IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 38,
                        onPressed: () =>
                            setSheetState(() => rating = i + 1.0),
                        icon: Icon(
                          i < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.star,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      hintText: 'Share your experience (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (rating < 1) {
                              showAppSnackBar(
                                  context, 'Please select a star rating.',
                                  isError: true);
                              return;
                            }
                            setSheetState(() => saving = true);
                            final ok = await fav.submitReview(
                              pgId: pg.id,
                              userId: user.uid,
                              userName: user.name,
                              rating: rating,
                              comment: commentController.text,
                            );
                            if (!sheetContext.mounted) return;
                            Navigator.of(sheetContext).pop();
                            if (!mounted) return;
                            showAppSnackBar(
                              this.context,
                              ok
                                  ? 'Thanks for your review!'
                                  : (fav.error ?? 'Could not save review'),
                              isError: !ok,
                            );
                          },
                    child: saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.6, color: Colors.white),
                          )
                        : const Text('Submit'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    commentController.dispose();
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final pg = context.watch<PgProvider>().findById(widget.pgId) ?? _fetched;

    if (pg == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _fetching
            ? const LoadingView(message: 'Loading PG...')
            : _notFound
                ? const EmptyView(
                    message: 'This PG is no longer available.',
                    icon: Icons.search_off_rounded,
                  )
                : const LoadingView(),
      );
    }

    final fav = context.watch<FavouriteProvider>();
    final textTheme = Theme.of(context).textTheme;
    final standardFeatures = {'Washing Machine', 'Wi-Fi', 'Parking'};

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildGallery(pg, fav),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --------------------------------------- name + rating
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(pg.name, style: textTheme.headlineMedium),
                    ),
                    if (pg.ratingCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.star.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 18, color: AppColors.star),
                            const SizedBox(width: 4),
                            Text(
                              '${pg.avgRating.toStringAsFixed(1)} (${pg.ratingCount})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  pg.rentText,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text('per month', style: textTheme.bodySmall),

                // ------------------------------------- address + contact
                const SizedBox(height: 18),
                _DetailRow(icon: Icons.location_on_outlined, text: pg.address),
                const SizedBox(height: 10),
                _DetailRow(
                  icon: Icons.phone_outlined,
                  text: pg.contact,
                  trailing: TextButton(
                    onPressed: () => _call(pg.contact),
                    child: const Text('Call'),
                  ),
                ),

                // ----------------------------------------------- features
                const SizedBox(height: 22),
                Text('Details', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _FeatureChip(
                        icon: Icons.people_outline, text: pg.genderType),
                    _FeatureChip(
                        icon: Icons.bed_outlined, text: pg.sharingText),
                    _FeatureChip(
                        icon: Icons.ac_unit,
                        text: pg.isAc ? 'AC' : 'Non-AC'),
                    _FeatureChip(
                        icon: Icons.restaurant_outlined, text: pg.food),
                  ],
                ),
                const SizedBox(height: 22),
                Text('Features', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _FeatureChip(
                      icon: Icons.local_laundry_service_outlined,
                      text: 'Washing Machine',
                      available: pg.hasWashingMachine,
                    ),
                    _FeatureChip(
                      icon: Icons.wifi,
                      text: 'Wi-Fi',
                      available: pg.hasWifi,
                    ),
                    _FeatureChip(
                      icon: Icons.local_parking,
                      text: 'Parking',
                      available: pg.hasParking,
                    ),
                    for (final f in pg.features)
                      if (!standardFeatures.contains(f))
                        _FeatureChip(icon: Icons.check_circle_outline, text: f),
                  ],
                ),

                // ------------------------------------------------- map
                if (pg.lat != 0 || pg.lng != 0) ...[
                  const SizedBox(height: 22),
                  Text('Location', style: textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 180,
                      child: GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: LatLng(pg.lat, pg.lng),
                          zoom: 15,
                        ),
                        markers: {
                          Marker(
                            markerId: MarkerId(pg.id),
                            position: LatLng(pg.lat, pg.lng),
                          ),
                        },
                        liteModeEnabled: true,
                        zoomControlsEnabled: false,
                        myLocationButtonEnabled: false,
                        mapToolbarEnabled: false,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _openMaps(pg),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Open in Maps'),
                  ),
                ],

                // ----------------------------------------------- reviews
                const SizedBox(height: 26),
                _ReviewsSection(
                  pg: pg,
                  onWriteReview: () => _showReviewSheet(pg),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _toggleCompare(pg.id),
                  icon: Icon(fav.isInCompare(pg.id)
                      ? Icons.check_box
                      : Icons.compare_arrows_rounded),
                  label: Text(fav.isInCompare(pg.id) ? 'Selected' : 'Compare'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _call(pg.contact),
                  icon: const Icon(Icons.call),
                  label: const Text('Call'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGallery(PgModel pg, FavouriteProvider fav) {
    final top = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: 290,
      child: Stack(
        children: [
          Positioned.fill(
            child: pg.photos.isEmpty
                ? Container(
                    color: AppColors.border,
                    child: const Center(
                      child: Icon(Icons.apartment_rounded,
                          size: 64, color: AppColors.textGrey),
                    ),
                  )
                : PageView.builder(
                    controller: _pageController,
                    itemCount: pg.photos.length,
                    onPageChanged: (i) => setState(() => _photoIndex = i),
                    itemBuilder: (_, i) => CachedNetworkImage(
                      imageUrl: pg.photos[i],
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.border,
                        child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.border,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
          ),
          // back button
          Positioned(
            top: top + 8,
            left: 12,
            child: _RoundButton(
              icon: Icons.arrow_back,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          // favourite heart
          Positioned(
            top: top + 8,
            right: 12,
            child: _RoundButton(
              icon: fav.isFavourite(pg.id)
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: fav.isFavourite(pg.id) ? Colors.red : AppColors.textDark,
              onTap: () => _toggleFavourite(pg.id),
            ),
          ),
          // page dots
          if (pg.photos.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pg.photos.length, (i) {
                  final active = i == _photoIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 7,
                    width: active ? 20 : 7,
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================== widgets

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _RoundButton({
    required this.icon,
    required this.onTap,
    this.color = AppColors.textDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? trailing;
  const _DetailRow({required this.icon, required this.text, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool available;

  const _FeatureChip({
    required this.icon,
    required this.text,
    this.available = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = available ? AppColors.primaryDark : AppColors.textGrey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: available
            ? AppColors.primary.withValues(alpha: 0.10)
            : AppColors.border.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            available ? text : '$text (not available)',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final PgModel pg;
  final VoidCallback onWriteReview;
  const _ReviewsSection({required this.pg, required this.onWriteReview});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fav = context.read<FavouriteProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Ratings & Reviews', style: textTheme.titleLarge),
            ),
            TextButton.icon(
              onPressed: onWriteReview,
              icon: const Icon(Icons.rate_review_outlined, size: 18),
              label: const Text('Write review'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        StreamBuilder<List<ReviewModel>>(
          stream: fav.reviewsStream(pg.id),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Could not load reviews.',
                  style: textTheme.bodySmall);
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final reviews = snapshot.data!;
            if (reviews.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'No reviews yet. Be the first to review this PG!',
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textGrey),
                ),
              );
            }
            return Column(
              children: [
                for (final r in reviews.take(6)) _ReviewTile(review: r),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final ReviewModel review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final date = review.createdAt == null
        ? ''
        : DateFormat('dd MMM yyyy').format(review.createdAt!);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(
                  review.userName.isEmpty
                      ? '?'
                      : review.userName[0].toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(review.userName, style: textTheme.titleMedium),
              ),
              Text(date, style: textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < review.rating.round()
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 18,
                color: AppColors.star,
              ),
            ),
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.comment, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}