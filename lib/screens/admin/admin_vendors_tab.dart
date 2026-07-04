import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/vendor_model.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';

class AdminVendorsTab extends ConsumerStatefulWidget {
  const AdminVendorsTab({super.key});

  @override
  ConsumerState<AdminVendorsTab> createState() => _AdminVendorsTabState();
}

class _AdminVendorsTabState extends ConsumerState<AdminVendorsTab> {
  final _searchController = TextEditingController();
  int _activeFilterIndex = 0; // 0: All, 1: Food, 2: Decor, 3: Photography, 4: Venue, 5: Removed
  final List<String> _filters = ["All", "Food & Catering", "Decor & Sound", "Photography", "Venue", "Removed"];
  late final Stream<List<VendorModel>> _vendorsStream;

  @override
  void initState() {
    super.initState();
    _vendorsStream = ref.read(firestoreServiceProvider).getAllVendors();
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(_filters.length, (index) {
            final active = _activeFilterIndex == index;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: active
                    ? AppColors.primaryTeal.withValues(alpha: 0.25)
                    : AppColors.glassWhite,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _activeFilterIndex = index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text(
                      _filters[index],
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: active ? AppColors.primaryTealLight : Colors.white60,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Remove Listing Flow
  void _showRemoveListingDialog(VendorModel vendor) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.backgroundCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.glassWhite)),
              title: Text("Remove Listing", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.secondaryBrick)),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Are you sure you want to remove this vendor listing? The owner will be notified with your reason.", style: TextStyle(color: Colors.white70, fontSize: 11)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: "Reason (min 20 chars)"),
                      validator: (val) => val!.trim().length < 20 ? "Must be 20+ chars" : null,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSubmitting = true);

                          final admin = ref.read(currentUserProvider).value;
                          final adminUid = admin?.id ?? '';
                          final reason = reasonController.text.trim();

                          try {
                            final firestore = ref.read(firestoreServiceProvider);

                            // Soft Delete vendor document
                            await firestore.updateVendor(vendor.id, {
                              'isRemoved': true,
                              'removedReason': reason,
                              'removedBy': adminUid,
                            });

                            // Send alert notification
                            await firestore.sendNotificationToUser(NotificationModel(
                              id: '',
                              userId: vendor.ownerId,
                              title: 'Vendor Listing Removed',
                              body: 'Your vendor listing "${vendor.name}" has been removed from Planora. Reason: $reason.',
                              type: 'vendor_removed',
                              isRead: false,
                              createdAt: DateTime.now(),
                            ));

                            // Log action
                            await firestore.logAdminActivity(
                              'removed_vendor',
                              'vendor',
                              vendor.name,
                              adminUid,
                            );

                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vendor listing removed successfully.")));
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                          } finally {
                            setDialogState(() => isSubmitting = false);
                          }
                        },
                  child: const Text("Remove"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Restore listing Flow
  Future<void> _restoreListing(VendorModel vendor) async {
    final admin = ref.read(currentUserProvider).value;
    final adminUid = admin?.id ?? '';

    try {
      final firestore = ref.read(firestoreServiceProvider);

      await firestore.updateVendor(vendor.id, {
        'isRemoved': false,
        'removedReason': FieldValue.delete(),
        'removedBy': FieldValue.delete(),
      });

      await firestore.sendNotificationToUser(NotificationModel(
        id: '',
        userId: vendor.ownerId,
        title: 'Vendor Listing Restored',
        body: 'Good news! Your vendor listing "${vendor.name}" has been reviewed and restored to Planora.',
        type: 'general',
        isRead: false,
        createdAt: DateTime.now(),
      ));

      await firestore.logAdminActivity('restored_vendor', 'vendor', vendor.name, adminUid);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vendor listing restored."), backgroundColor: Colors.teal));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter section
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: "Search Vendor Listing",
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: "Enter name or city...",
                  ),
                ),
                const SizedBox(height: 12),
                _buildFilterChips(),
              ],
            ),
          ),

          // Vendors Stream List
          Expanded(
            child: StreamBuilder<List<VendorModel>>(
              stream: _vendorsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Could not load vendors.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                  );
                }
                final list = snapshot.data!;
                final query = _searchController.text.trim().toLowerCase();

                final filtered = list.where((vendor) {
                  final matchQuery = vendor.name.toLowerCase().contains(query) || vendor.city.toLowerCase().contains(query);
                  if (!matchQuery) return false;

                  final dynamic isSoftRemoved = vendor.toJson()['isRemoved'] == true;

                  if (_activeFilterIndex == 0) return true; // All
                  if (_activeFilterIndex == 1) return vendor.category == VendorCategory.catering && !isSoftRemoved;
                  if (_activeFilterIndex == 2) return vendor.category == VendorCategory.decoration && !isSoftRemoved;
                  if (_activeFilterIndex == 3) return vendor.category == VendorCategory.photography && !isSoftRemoved;
                  if (_activeFilterIndex == 4) return vendor.category == VendorCategory.venue && !isSoftRemoved;
                  if (_activeFilterIndex == 5) return isSoftRemoved;
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      "No listings found.",
                      style: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final vendor = filtered[index];
                    return _buildVendorCard(vendor);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorCard(VendorModel vendor) {
    final isRemoved = vendor.toJson()['isRemoved'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
              children: [
                // Cover Image or Category icon fallback
                CircleAvatar(
                  radius: 24,
                  backgroundImage: vendor.portfolioImages.isNotEmpty ? NetworkImage(vendor.portfolioImages.first) : null,
                  backgroundColor: Colors.white10,
                  child: vendor.portfolioImages.isEmpty
                      ? const Icon(Icons.storefront_rounded, color: Colors.white70)
                      : null,
                ),
                const SizedBox(width: 14),
                // Text details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vendor.name,
                              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTeal.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              vendor.category.name.toUpperCase(),
                              style: const TextStyle(color: AppColors.primaryTealLight, fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${vendor.city} • From PKR ${vendor.priceRange.min.toStringAsFixed(0)}",
                        style: GoogleFonts.inter(color: Colors.white54, fontSize: 10),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 12),
                          const SizedBox(width: 2),
                          Text("${vendor.rating} (${vendor.reviewCount} reviews)", style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Removal switch/options
                IconButton(
                  icon: Icon(
                    isRemoved ? Icons.replay_circle_filled_rounded : Icons.delete_outline_rounded,
                    color: isRemoved ? Colors.tealAccent : Colors.redAccent,
                  ),
                  onPressed: () {
                    if (isRemoved) {
                      _restoreListing(vendor);
                    } else {
                      _showRemoveListingDialog(vendor);
                    }
                  },
                ),
              ],
            ),
    );
  }
}
