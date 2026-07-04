import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/booking_model.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

class BookingsTab extends ConsumerStatefulWidget {
  const BookingsTab({super.key});

  @override
  ConsumerState<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends ConsumerState<BookingsTab> {
  final _currencyFormat = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);
  String _selectedFilter = 'All'; // All, Pending, Confirmed, Completed, Declined

  Color _colorForStatus(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return Colors.amber;
      case BookingStatus.confirmed:
        return AppColors.primaryTealLight;
      case BookingStatus.completed:
        return AppColors.success;
      case BookingStatus.declined:
        return AppColors.secondaryBrickLight;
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
          'Bookings & Requests',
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
                  return const Center(child: Text('User profile not loaded.'));
                }

                return StreamBuilder<List<VendorModel>>(
                  stream: firestore.getOwnerListings(user.id),
                  builder: (context, listingsSnapshot) {
                    if (listingsSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                    }

                    final listings = listingsSnapshot.data ?? [];
                    if (listings.isEmpty) {
                      return EmptyState(
                        icon: Icons.calendar_month_outlined,
                        title: 'No Listings Found',
                        subtitle: 'Create a listing first to start receiving bookings.',
                        actionText: 'Add Service Listing',
                        onAction: () {
                          HapticFeedback.lightImpact();
                          context.push('/vendor/create-listing');
                        },
                      );
                    }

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

                        // Filter Bookings
                        final filteredBookings = bookings.where((b) {
                          if (_selectedFilter == 'All') return true;
                          return b.status.name.toLowerCase() == _selectedFilter.toLowerCase();
                        }).toList();

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Horizontal Filter Scroll Row
                            _buildFilterBar(),
                            const SizedBox(height: 12),

                            // List of Bookings
                            Expanded(
                              child: filteredBookings.isEmpty
                                  ? _buildEmptyState()
                                  : ListView.builder(
                                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                      itemCount: filteredBookings.length,
                                      itemBuilder: (context, index) {
                                        final booking = filteredBookings[index];
                                        return _buildBookingItem(booking, firestore);
                                      },
                                    ),
                            ),
                          ],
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

  Widget _buildFilterBar() {
    final filters = ['All', 'Pending', 'Confirmed', 'Completed', 'Declined'];
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(
                filter,
                style: GoogleFonts.inter(
                  color: isSelected ? Colors.white : Colors.white60,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
              selected: isSelected,
              selectedColor: AppColors.primaryTeal,
              backgroundColor: AppColors.glassWhite,
              side: BorderSide(
                color: isSelected ? AppColors.primaryTealLight : Colors.white10,
                width: 0.5,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onSelected: (val) {
                HapticFeedback.lightImpact();
                setState(() {
                  _selectedFilter = filter;
                });
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return EmptyState(
      icon: Icons.event_busy_rounded,
      title: 'No $_selectedFilter Bookings',
      subtitle: 'There are currently no bookings matching this status.',
    );
  }

  Widget _buildBookingItem(BookingModel booking, var firestore) {
    final dateStr = DateFormat('dd MMM yyyy').format(booking.date);
    final amountStr = _currencyFormat.format(booking.amount);
    final statusColor = _colorForStatus(booking.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    booking.eventName,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    booking.status.name.toUpperCase(),
                    style: GoogleFonts.inter(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Row 2: Client & Date info
            Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 13, color: Colors.white54),
                const SizedBox(width: 6),
                Text(
                  booking.clientName,
                  style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                ),
                const Spacer(),
                const Icon(Icons.calendar_month_outlined, size: 13, color: Colors.white54),
                const SizedBox(width: 6),
                Text(
                  dateStr,
                  style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Row 3: Service Listing Name & Amount
            Row(
              children: [
                const Icon(Icons.storefront_outlined, size: 13, color: Colors.white54),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.vendorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: Colors.white60, fontSize: 11),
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

            if (booking.message.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.02),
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

            // Row 4: Accept/Decline Buttons for Pending
            if (booking.status == BookingStatus.pending) ...[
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
                              const SnackBar(content: Text('Booking request declined.')),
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
                              const SnackBar(content: Text('Booking request confirmed!')),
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
                        'Confirm',
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (booking.status == BookingStatus.confirmed) ...[
              // Option to complete booking
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    try {
                      await firestore.updateBookingStatus(booking.id, BookingStatus.completed.name);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Booking marked as completed!')),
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
                    backgroundColor: AppColors.primaryTeal.withValues(alpha: 0.15),
                    foregroundColor: AppColors.primaryTealLight,
                    side: const BorderSide(color: AppColors.primaryTeal, width: 0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 14),
                  label: Text(
                    'Mark Completed',
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
