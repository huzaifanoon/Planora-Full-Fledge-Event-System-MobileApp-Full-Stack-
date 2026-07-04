import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../config/app_colors.dart';
import '../models/vendor_model.dart';
import '../services/analytics_service.dart';
import 'glass_card.dart';

class VendorCard extends ConsumerWidget {
  const VendorCard({required this.vendor, super.key});

  final VendorModel vendor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryColor = _categoryColor(vendor.category);
    final currency = NumberFormat.decimalPattern('en_PK');

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        await AnalyticsService.logVendorViewed(vendor.id);
        if (context.mounted) {
          context.push('/attendee/vendor/${vendor.id}', extra: vendor);
        }
      },
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: categoryColor.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(
                    _categoryIcon(vendor.category),
                    color: categoryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      _Badge(
                        text: _categoryLabel(vendor.category),
                        color: categoryColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ...List.generate(5, (index) {
                  return Icon(
                    index < vendor.rating.round()
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 18,
                  );
                }),
                const SizedBox(width: 6),
                Text(
                  '${vendor.rating.toStringAsFixed(1)} (${vendor.reviewCount})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'PKR ${currency.format(vendor.priceRange.min.round())} - ${currency.format(vendor.priceRange.max.round())}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryTealLight,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    vendor.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                _Badge(
                  text: vendor.isAvailable ? 'Available' : 'Booked',
                  color: vendor.isAvailable
                      ? AppColors.success
                      : AppColors.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

IconData vendorCategoryIcon(VendorCategory category) => _categoryIcon(category);

Color vendorCategoryColor(VendorCategory category) => _categoryColor(category);

String vendorCategoryLabel(VendorCategory category) => _categoryLabel(category);

IconData _categoryIcon(VendorCategory category) {
  return switch (category) {
    VendorCategory.venue => Icons.location_city_rounded,
    VendorCategory.catering => Icons.restaurant_menu_rounded,
    VendorCategory.photography => Icons.camera_alt_rounded,
    VendorCategory.decoration => Icons.celebration_rounded,
    VendorCategory.transport => Icons.directions_car_rounded,
    VendorCategory.music => Icons.music_note_rounded,
    VendorCategory.mehendi => Icons.brush_rounded,
    VendorCategory.makeup => Icons.face_retouching_natural_rounded,
    VendorCategory.other => Icons.storefront_rounded,
  };
}

Color _categoryColor(VendorCategory category) {
  return switch (category) {
    VendorCategory.venue => AppColors.primaryTealLight,
    VendorCategory.catering => Colors.orangeAccent,
    VendorCategory.photography => Colors.lightBlueAccent,
    VendorCategory.decoration => Colors.pinkAccent,
    VendorCategory.transport => Colors.purpleAccent,
    VendorCategory.music => Colors.amber,
    VendorCategory.mehendi => Colors.greenAccent,
    VendorCategory.makeup => Colors.redAccent,
    VendorCategory.other => AppColors.secondaryBrickLight,
  };
}

String _categoryLabel(VendorCategory category) {
  return switch (category) {
    VendorCategory.venue => 'Venue',
    VendorCategory.catering => 'Catering',
    VendorCategory.photography => 'Photography',
    VendorCategory.decoration => 'Decoration',
    VendorCategory.transport => 'Transport',
    VendorCategory.music => 'Music',
    VendorCategory.mehendi => 'Mehndi',
    VendorCategory.makeup => 'Makeup',
    VendorCategory.other => 'Other',
  };
}
