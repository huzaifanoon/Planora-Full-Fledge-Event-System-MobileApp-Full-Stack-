import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

class MyListingsTab extends ConsumerStatefulWidget {
  const MyListingsTab({super.key});

  @override
  ConsumerState<MyListingsTab> createState() => _MyListingsTabState();
}

class _MyListingsTabState extends ConsumerState<MyListingsTab> {
  final _currencyFormat = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);

  IconData _iconForCategory(VendorCategory category) {
    switch (category) {
      case VendorCategory.venue:
        return Icons.home_work_outlined;
      case VendorCategory.catering:
        return Icons.restaurant_outlined;
      case VendorCategory.photography:
        return Icons.camera_alt_outlined;
      case VendorCategory.decoration:
        return Icons.design_services_outlined;
      case VendorCategory.transport:
        return Icons.directions_bus_outlined;
      case VendorCategory.music:
        return Icons.music_note_outlined;
      case VendorCategory.mehendi:
        return Icons.brush_outlined;
      case VendorCategory.makeup:
        return Icons.face_retouching_natural_outlined;
      case VendorCategory.other:
        return Icons.miscellaneous_services_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final firestore = ref.watch(firestoreServiceProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        title: Text(
          'My Listings',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.backgroundDark, Color(0xFF0D1424), AppColors.backgroundDark],
              ),
            ),
          ),
          SafeArea(
            child: userAsync.when(
              data: (user) {
                if (user == null) {
                  return const Center(child: Text('User details not loaded.'));
                }

                return StreamBuilder<List<VendorModel>>(
                  stream: firestore.getOwnerListings(user.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                    }

                    final listings = snapshot.data ?? [];

                    if (listings.isEmpty) {
                      return EmptyState(
                        icon: Icons.storefront_outlined,
                        title: 'No Listings Yet',
                        subtitle: 'Publish your professional services to start receiving client bookings.',
                        actionText: 'Create Listing',
                        onAction: () {
                          context.push('/vendor/create-listing');
                        },
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: listings.length,
                      itemBuilder: (context, index) {
                        final vendor = listings[index];
                        final minPriceStr = _currencyFormat.format(vendor.priceRange.min);
                        final maxPriceStr = _currencyFormat.format(vendor.priceRange.max);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  context.push('/vendor/create-listing', extra: vendor);
                                },
                                child: GlassCard(
                                  padding: const EdgeInsets.all(16),
                                  borderRadius: 12,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Category Icon Badge
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryTeal.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColors.primaryTeal.withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Icon(
                                          _iconForCategory(vendor.category),
                                          color: AppColors.primaryTealLight,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 16),

                                      // Details
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              vendor.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              vendor.category.name.toUpperCase(),
                                              style: GoogleFonts.inter(
                                                color: Colors.white38,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              '$minPriceStr - $maxPriceStr',
                                              style: GoogleFonts.outfit(
                                                color: AppColors.primaryTealLight,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Availability Toggle Switch
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Switch(
                                            value: vendor.isAvailable,
                                            activeColor: AppColors.primaryTealLight,
                                            activeTrackColor: AppColors.primaryTeal.withValues(alpha: 0.38),
                                            inactiveThumbColor: Colors.grey,
                                            inactiveTrackColor: Colors.white12,
                                            onChanged: (val) async {
                                              HapticFeedback.lightImpact();
                                              try {
                                                await firestore.updateVendor(vendor.id, {'isAvailable': val});
                                              } catch (e) {
                                                if (mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Failed: $e')),
                                                  );
                                                }
                                              }
                                            },
                                          ),
                                          Text(
                                            vendor.isAvailable ? 'Available' : 'Paused',
                                            style: GoogleFonts.inter(
                                              color: vendor.isAvailable ? AppColors.success : Colors.white30,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight)),
              error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.white))),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push('/vendor/create-listing');
        },
        backgroundColor: AppColors.primaryTeal,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}
