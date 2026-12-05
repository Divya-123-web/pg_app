import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/pg_model.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/quote_card.dart';
import '../../widgets/state_widgets.dart';
import 'edit_pg_screen.dart';

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pgs = context.watch<PgProvider>();
    final pg = pgs.ownerPg;

    if (pgs.ownerLoading) {
      return const LoadingView(message: 'Loading your PG...');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const QuoteCard(),
        const SizedBox(height: 20),
        if (pg == null) ...[
          const SizedBox(height: 40),
          const EmptyView(
            icon: Icons.add_home_work_outlined,
            message: 'No PG listed yet.',
            subMessage: 'Add your PG so users can find it.',
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Add My PG',
            icon: Icons.add,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditPgScreen()),
            ),
          ),
        ] else
          _PgSummary(pg: pg),
      ],
    );
  }
}

class _PgSummary extends StatelessWidget {
  final PgModel pg;
  const _PgSummary({required this.pg});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ------------------------------------------------------ photos
        if (pg.photos.isNotEmpty)
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: pg.photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: pg.photos[i],
                  width: 260,
                  height: 190,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    width: 260,
                    color: AppColors.border,
                  ),
                  errorWidget: (_, __, ___) => Container(
                    width: 260,
                    color: AppColors.border,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
          )
        else
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                const Center(child: Icon(Icons.image_not_supported_outlined)),
          ),
        const SizedBox(height: 16),

        // ---------------------------------------------------- name/info
        Text(pg.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_on_outlined,
                size: 18, color: AppColors.textGrey),
            const SizedBox(width: 4),
            Expanded(child: Text(pg.address)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.phone_outlined,
                size: 18, color: AppColors.textGrey),
            const SizedBox(width: 4),
            Text(pg.contact),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          pg.rentText,
          style: theme.textTheme.titleLarge?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),

        // -------------------------------------------------------- stats
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.favorite,
                color: AppColors.error,
                value: '${pg.favCount}',
                label: pg.favCount == 1 ? 'Favourite' : 'Favourites',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.star_rounded,
                color: AppColors.star,
                value: pg.ratingCount == 0
                    ? '-'
                    : pg.avgRating.toStringAsFixed(1),
                label: '${pg.ratingCount} '
                    '${pg.ratingCount == 1 ? 'Review' : 'Reviews'}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // ------------------------------------------------------ details
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(label: Text(pg.genderType)),
            Chip(label: Text(pg.roomType)),
            Chip(label: Text(pg.food)),
            Chip(label: Text(pg.sharingText)),
          ],
        ),
        if (pg.features.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Features', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: pg.features
                .map(
                  (f) => Chip(
                    avatar: const Icon(Icons.check_circle,
                        size: 16, color: AppColors.primary),
                    label: Text(f),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Edit PG',
          icon: Icons.edit_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => EditPgScreen(pg: pg)),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          )),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}