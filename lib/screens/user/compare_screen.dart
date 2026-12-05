import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/pg_model.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/state_widgets.dart';
import 'pg_details_screen.dart';

class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavouriteProvider>();
    final pgProvider = context.watch<PgProvider>();

    final pgs = fav.compareIds
        .map(pgProvider.findById)
        .whereType<PgModel>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare PGs'),
        actions: [
          if (pgs.isNotEmpty)
            TextButton(
              onPressed: fav.clearCompare,
              child: const Text('Clear'),
            ),
        ],
      ),
      body: pgs.length < 2
          ? EmptyView(
              icon: Icons.compare_arrows_rounded,
              message: 'Select at least 2 PGs to compare',
              subMessage: pgs.length == 1
                  ? 'You have selected 1. Add one more.'
                  : 'Use the Compare button on a PG.',
              actionLabel: 'Go back',
              onAction: () => Navigator.of(context).pop(),
            )
          : _CompareTable(pgs: pgs),
    );
  }
}

class _CompareTable extends StatelessWidget {
  final List<PgModel> pgs;
  const _CompareTable({required this.pgs});

  static const double _labelWidth = 96;

  @override
  Widget build(BuildContext context) {
    final fav = context.read<FavouriteProvider>();
    final screenWidth = MediaQuery.of(context).size.width;

    // Two PGs fill the screen; more than that scroll sideways.
    final colWidth = ((screenWidth - _labelWidth - 32) / pgs.length)
        .clamp(150.0, 260.0)
        .toDouble();

    final cheapest =
        pgs.map((p) => p.rentMin).reduce((a, b) => a < b ? a : b);

    TableRow row(String label, Widget Function(PgModel) cell) {
      return TableRow(
        children: [
          _LabelCell(label),
          for (final pg in pgs) _Cell(child: cell(pg)),
        ],
      );
    }

    Widget text(String value, {bool bold = false, Color? color}) => Text(
          value.isEmpty ? '-' : value,
          style: TextStyle(
            fontSize: 13,
            height: 1.3,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            color: color ?? AppColors.textDark,
          ),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.top,
          columnWidths: {
            0: const FixedColumnWidth(_labelWidth),
            for (var i = 0; i < pgs.length; i++)
              i + 1: FixedColumnWidth(colWidth),
          },
          border: const TableBorder(
            horizontalInside: BorderSide(color: AppColors.border),
          ),
          children: [
            // ---------------------------------------------- header row
            TableRow(
              children: [
                const SizedBox(),
                for (final pg in pgs)
                  _Cell(
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PgDetailsScreen(pgId: pg.id),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 90,
                              width: double.infinity,
                              child: pg.firstPhoto == null
                                  ? Container(
                                      color: AppColors.border,
                                      child: const Icon(
                                          Icons.apartment_rounded,
                                          color: AppColors.textGrey),
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: pg.firstPhoto!,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => Container(
                                        color: AppColors.border,
                                        child: const Icon(
                                            Icons.broken_image_outlined),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            pg.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          TextButton.icon(
                            onPressed: () => fav.toggleCompare(pg.id),
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('Remove'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // ---------------------------------------------- data rows
            row('Rent', (pg) {
              final best = pg.rentMin == cheapest;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  text(pg.rentText,
                      bold: true,
                      color: best ? AppColors.primary : AppColors.textDark),
                  if (best)
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text('Lowest',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700)),
                    ),
                ],
              );
            }),
            row('Sharing', (pg) => text(pg.sharingText)),
            row('Room', (pg) => text(pg.roomType)),
            row('Food', (pg) => text(pg.food)),
            row('For', (pg) => text(pg.genderType)),
            row(
              'Rating',
              (pg) => text(pg.ratingCount == 0
                  ? 'No ratings'
                  : '${pg.avgRating.toStringAsFixed(1)} / 5 (${pg.ratingCount})'),
            ),
            row('Features', (pg) => text(pg.features.join(', '))),
            row('Location', (pg) => text(pg.address)),
            row('Contact', (pg) => text(pg.contact)),
          ],
        ),
      ),
    );
  }
}

class _LabelCell extends StatelessWidget {
  final String label;
  const _LabelCell(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 8, 14),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textGrey,
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final Widget child;
  const _Cell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: child,
    );
  }
}