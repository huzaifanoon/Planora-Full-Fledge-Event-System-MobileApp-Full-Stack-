import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/event_model.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';

class AdminUserDetailScreen extends ConsumerStatefulWidget {
  final String userId;
  const AdminUserDetailScreen({super.key, required this.userId});

  @override
  ConsumerState<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends ConsumerState<AdminUserDetailScreen> {
  // Change Role dialog wrapper
  void _changeRole(UserModel user) {
    UserRole selected = user.role;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.backgroundCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.glassWhite)),
              title: Text("Change Role", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
              content: DropdownButtonFormField<UserRole>(
                value: selected,
                decoration: const InputDecoration(labelText: "Role Selection"),
                items: [UserRole.attendee, UserRole.organizer, UserRole.vendor]
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.name.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selected = val);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                  onPressed: () async {
                    final admin = ref.read(currentUserProvider).value;
                    try {
                      await ref.read(firestoreServiceProvider).updateUser(user.id, {'role': selected.name});
                      await ref.read(firestoreServiceProvider).logAdminActivity(
                        'changed_role',
                        'user',
                        "${user.name} to ${selected.name.toUpperCase()}",
                        admin?.id ?? '',
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("User role updated successfully!")));
                    } catch (e) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                    }
                  },
                  child: const Text("Update"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Remove/Ban User dialog wrapper
  void _removeUser(UserModel user) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isBanning = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.backgroundCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.glassWhite)),
              title: Text("Remove / Ban User", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.redAccent)),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Are you sure you want to permanently delete this user document?", style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: "Reason (min 20 chars)"),
                      validator: (val) => val!.trim().length < 20 ? "Must be 20+ characters" : null,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
                  onPressed: isBanning
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isBanning = true);

                          final admin = ref.read(currentUserProvider).value;
                          final adminUid = admin?.id ?? '';

                          try {
                            final firestore = ref.read(firestoreServiceProvider);

                            if (user.role == UserRole.organizer) {
                              final events = await firestore.eventsCollection.where('organizerId', isEqualTo: user.id).get();
                              for (final doc in events.docs) {
                                await doc.reference.update({'isRemoved': true, 'removedReason': 'Organizer account removed', 'removedBy': adminUid});
                              }
                            }
                            if (user.role == UserRole.vendor) {
                              final listings = await firestore.vendorsCollection.where('ownerId', isEqualTo: user.id).get();
                              for (final doc in listings.docs) {
                                await doc.reference.update({'isRemoved': true, 'removedReason': 'Vendor account removed', 'removedBy': adminUid});
                              }
                            }

                            await firestore.usersCollection.doc(user.id).delete();
                            await firestore.logAdminActivity('removed_user', 'user', user.name, adminUid);

                            Navigator.pop(context); // Dialog
                            if (mounted) Navigator.pop(context); // Screen

                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("User ${user.name} removed."), backgroundColor: Colors.red));
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                          } finally {
                            setDialogState(() => isBanning = false);
                          }
                        },
                  child: const Text("Confirm Ban"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final userStream = firestore.getUser(widget.userId);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        title: Text("User Profile", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Stack(
        children: [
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
            child: StreamBuilder<UserModel?>(
              stream: userStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                }
                final user = snapshot.data;
                if (user == null) {
                  return const Center(child: Text("Profile details unavailable. User may have been removed."));
                }

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Profile Card top header
                            Center(
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 40,
                                    backgroundImage: user.profileImageUrl.isNotEmpty ? NetworkImage(user.profileImageUrl) : null,
                                    backgroundColor: Colors.white10,
                                    child: user.profileImageUrl.isEmpty
                                        ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : 'P', style: const TextStyle(fontSize: 24, color: Colors.white70))
                                        : null,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(user.name, style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: (user.role == UserRole.organizer ? AppColors.primaryTeal : AppColors.secondaryBrick).withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(user.role.name.toUpperCase(), style: TextStyle(color: user.role == UserRole.organizer ? AppColors.primaryTealLight : AppColors.secondaryBrickLight, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // General details card
                            _buildGlassCard(
                              child: Column(
                                children: [
                                  _buildDetailRow(Icons.email_outlined, "Email address", user.email),
                                  const Divider(color: Colors.white10),
                                  _buildDetailRow(Icons.phone_outlined, "Phone Number", user.phone.isNotEmpty ? user.phone : 'N/A'),
                                  const Divider(color: Colors.white10),
                                  _buildDetailRow(Icons.place_outlined, "Location City", user.city),
                                  const Divider(color: Colors.white10),
                                  _buildDetailRow(Icons.calendar_today_outlined, "Registration date", DateFormat('yyyy-MM-dd HH:mm').format(user.createdAt)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Biography text card
                            _buildGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Short Biography", style: GoogleFonts.outfit(color: Colors.tealAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  Text(user.bio.isNotEmpty ? user.bio : "No bio text added yet.", style: GoogleFonts.inter(color: Colors.white70, fontSize: 12, height: 1.5)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Role specific content
                            if (user.role == UserRole.organizer) ...[
                              Text("Created Events", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 10),
                              _buildOrganizerEventsList(firestore, user.id),
                            ] else if (user.role == UserRole.vendor) ...[
                              Text("Marketplace Listings", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 10),
                              _buildVendorListingsList(firestore, user.id),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Bottom Action Row
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.backgroundDark,
                        border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                              icon: const Icon(Icons.shield_outlined, size: 16),
                              label: const Text("Change Role"),
                              onPressed: () => _changeRole(user),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
                              icon: const Icon(Icons.delete_forever_rounded, size: 16),
                              label: const Text("Remove User"),
                              onPressed: () => _removeUser(user),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryTealLight, size: 16),
          const SizedBox(width: 12),
          Text(label, style: GoogleFonts.inter(color: Colors.white38, fontSize: 12)),
          const Spacer(),
          Text(value, style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildOrganizerEventsList(dynamic firestore, String organizerId) {
    final stream = firestore.getOrganizerEvents(organizerId);
    return StreamBuilder<List<EventModel>>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Text("No events created yet.", style: TextStyle(color: Colors.white38, fontSize: 12));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final e = list[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              subtitle: Text("${e.category.name.toUpperCase()} • ${e.city}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
              trailing: Text(e.status.name.toUpperCase(), style: const TextStyle(color: Colors.tealAccent, fontSize: 11, fontWeight: FontWeight.bold)),
            );
          },
        );
      },
    );
  }

  Widget _buildVendorListingsList(dynamic firestore, String ownerId) {
    // Stream listings matching ownerId
    final stream = firestore.getOwnerListings(ownerId);
    return StreamBuilder<List<VendorModel>>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Text("No listings registered yet.", style: TextStyle(color: Colors.white38, fontSize: 12));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final v = list[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(v.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              subtitle: Text("${v.category.name.toUpperCase()} • ${v.city}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
              trailing: Icon(v.isAvailable ? Icons.check_circle : Icons.cancel, color: v.isAvailable ? Colors.tealAccent : Colors.redAccent, size: 16),
            );
          },
        );
      },
    );
  }
}
