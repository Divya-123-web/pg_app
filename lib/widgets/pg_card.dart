import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pg_app/models/pg_model.dart';

import '../core/app_theme.dart';

class PgCard extends StatelessWidget {
  final PgModel pg;
  final VoidCallback onTap;
  final bool isFavourite;
  final VoidCallback? onFavourite; // null hides the heart button
  final double? distanceKm; // shown when not null
  final bool showCompare;
  final bool compareSelected;
  final VoidCallback? onCompare;

  const PgCard({
    super.key,
    required this.pg,
    required this.onTap,
    this.isFavourite = false,
    this.onFavourite,
    this.distanceKm,
    this.showCompare = false,
    this.compareSelected = false,
    this.onCompare,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ------------------------------------------------ photo + heart
            Stack(
              children: [
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: pg.firstPhoto == null
                      ? _photoPlaceholder()
                      : CachedNetworkImage(
                          imageUrl: pg.firstPhoto!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppColors.border,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, __, ___) => _photoPlaceholder(),
                        ),
                ),
                if (onFavourite != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onFavourite,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            isFavourite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color:
                                isFavourite ? Colors.red : AppColors.textGrey,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: _Badge(text: pg.genderType),
                ),
              ],
            ),

            // --------------------------------------------------------- details
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          pg.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      if (pg.ratingCount > 0) ...[
                        const Icon(Icons.star_rounded,
                            size: 18, color: AppColors.star),
                        const SizedBox(width: 2),
                        Text(
                          pg.avgRating.toStringAsFixed(1),
                          style: textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: distanceKm == null
                        ? pg.address
                        : '${pg.address}  •  ${distanceKm!.toStringAsFixed(1)} km',
                  ),
                  const SizedBox(height: 4),
                  _InfoRow(icon: Icons.phone_outlined, text: pg.contact),
                  const SizedBox(height: 10),
                  Text(
                    pg.rentText,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Tag(text: pg.sharingText),
                      _Tag(text: pg.roomType),
                      _Tag(text: pg.food),
                      if (pg.hasWifi) const _Tag(text: 'Wi-Fi'),
                      if (pg.hasParking) const _Tag(text: 'Parking'),
                      if (pg.hasWashingMachine)
                        const _Tag(text: 'Washing Machine'),
                    ],
                  ),
                  if (showCompare) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: onCompare,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              compareSelected
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: AppColors.primary,
                              size: 22,
                            ),
                            const SizedBox(width: 6),
                            Text('Compare', style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoPlaceholder() {
    return Container(
      color: AppColors.border,
      child: const Center(
        child: Icon(Icons.apartment_rounded,
            size: 48, color: AppColors.textGrey),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textGrey),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryDark.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}