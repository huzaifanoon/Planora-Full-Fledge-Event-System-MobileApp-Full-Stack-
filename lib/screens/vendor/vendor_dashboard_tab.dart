import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/booking_model.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/glass_card.dart';

class VendorDashboardTab extends ConsumerStatefulWidget {
  const VendorDashboardTab({super.key});

  @override
  ConsumerState<VendorDashboardTab> createState() => _VendorDashboardTabState();
}

class _VendorHomeScreenState {
  static final currencyFormat = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);
}

class _VendorDashboardTabState extends ConsumerState<VendorDashboardTab> {
  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final firestore = ref.watch(firestoreServiceProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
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
                  return const Center(child: Text('User profile not found.'));
                }

                return StreamBuilder<List<VendorModel>>(
                  stream: firestore.getOwnerListings(user.id),
                  builder: (context, listingsSnapshot) {
                    if (listingsSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                    }

                    final listings = listingsSnapshot.data ?? [];
                    final listingIds = listings.map((l) => l.id).toList();

                    return StreamBuilder<List<BookingModel>>(
                      stream: firestore.getOwnerBookings(listingIds),
                      builder: (context, bookingsSnapshot) {
                        if (bookingsSnapshot.connectionState == ConnectionState.waiting &&
                            !bookingsSnapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                          );
                        }

                        if (bookingsSnapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Could not load bookings.\n${bookingsSnapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          );
                        }

                        final bookings = bookingsSnapshot.data ?? [];
                        final pendingBookings = bookings.where((b) => b.status == BookingStatus.pending).toList();
                        final confirmedBookings = bookings.where((b) => b.status == BookingStatus.confirmed).toList();
                        final totalEarnings = bookings
                            .where((b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.completed)
                            .fold<double>(0, (sum, b) => sum + b.amount);

                        return RefreshIndicator(
                          onRefresh: () async {
                            HapticFeedback.mediumImpact();
                          },
                          color: AppColors.primaryTealLight,
                          backgroundColor: AppColors.backgroundCard,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Welcome Header
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Welcome back,',
                                            style: GoogleFonts.inter(
                                              color: Colors.white60,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            user.name,
                                            style: GoogleFonts.outfit(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryBrick.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.secondaryBrick.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.storefront_rounded, size: 14, color: AppColors.secondaryBrickLight),
                                          const SizedBox(width: 6),
                                          Text(
                                            'VENDOR',
                                            style: GoogleFonts.outfit(
                                              color: AppColors.secondaryBrickLight,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                // Quick Action Button
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryTeal.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: AppColors.primaryTeal.withValues(alpha: 0.25)),
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            context.push('/vendor/create-listing');
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primaryTeal.withValues(alpha: 0.2),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.add_rounded,
                                                    color: AppColors.primaryTealLight,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Add New Service Listing',
                                                        style: GoogleFonts.outfit(
                                                          color: Colors.white,
                                                          fontSize: 15,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Create a new listing in the vendor marketplace',
                                                        style: GoogleFonts.inter(
                                                          color: Colors.white60,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.chevron_right_rounded,
                                                  color: Colors.white38,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Grid Stats Cards
                                GridView.count(
                                  crossAxisCount: 2,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.4,
                                  children: [
                                    _buildStatCard(
                                      'Total Listings',
                                      listings.length.toString(),
                                      Icons.list_alt_rounded,
                                      AppColors.primaryTealLight,
                                    ),
                                    _buildStatCard(
                                      'Pending Bookings',
                                      pendingBookings.length.toString(),
                                      Icons.pending_actions_rounded,
                                      Colors.amber,
                                    ),
                                    _buildStatCard(
                                      'Confirmed Bookings',
                                      confirmedBookings.length.toString(),
                                      Icons.check_circle_outline_rounded,
                                      AppColors.success,
                                    ),
                                    _buildStatCard(
                                      'Total Earnings',
                                      _VendorHomeScreenState.currencyFormat.format(totalEarnings),
                                      Icons.monetization_on_outlined,
                                      Colors.greenAccent,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),

                                // Recent Booking Requests Header
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Booking Requests',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (pendingBookings.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${pendingBookings.length} Pending',
                                          style: GoogleFonts.inter(
                                            color: Colors.amber,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Requests List
                                if (pendingBookings.isEmpty)
                                  _buildEmptyBookingsCard()
                                else
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: pendingBookings.length,
                                    itemBuilder: (context, index) {
                                      final booking = pendingBookings[index];
                                      return _buildBookingCard(booking, firestore);
                                    },
                                  ),
                              ],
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
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBookingsCard() {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      borderRadius: 12,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 40,
            color: Colors.white24,
          ),
          const SizedBox(height: 12),
          Text(
            'All caught up!',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'New booking requests will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: Colors.white38,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BookingModel booking, var firestore) {
    final dateStr = DateFormat('dd MMM yyyy').format(booking.date);
    final amountStr = _VendorHomeScreenState.currencyFormat.format(booking.amount);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    booking.eventName,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  amountStr,
                  style: GoogleFonts.outfit(
                    color: AppColors.primaryTealLight,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_rounded, size: 12, color: Colors.white54),
                const SizedBox(width: 6),
                Text(
                  booking.clientName,
                  style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                ),
                const Spacer(),
                const Icon(Icons.calendar_month_rounded, size: 12, color: Colors.white54),
                const SizedBox(width: 6),
                Text(
                  dateStr,
                  style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            if (booking.message.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '"${booking.message}"',
                  style: GoogleFonts.inter(
                    color: Colors.white54,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      try {
                        await firestore.updateBookingStatus(booking.id, BookingStatus.declined.name);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Booking declined.')),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.secondaryBrickLight,
                      side: const BorderSide(color: AppColors.secondaryBrick),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      'Decline',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      try {
                        await firestore.updateBookingStatus(booking.id, BookingStatus.confirmed.name);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Booking accepted!')),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      'Accept',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
