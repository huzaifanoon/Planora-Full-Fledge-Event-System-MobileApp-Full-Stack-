import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';

class AdminUsersTab extends ConsumerStatefulWidget {
  const AdminUsersTab({super.key});

  @override
  ConsumerState<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<AdminUsersTab> {
  final _searchController = TextEditingController();
  int _activeFilterIndex = 0; // 0: All, 1: Attendees, 2: Organizers, 3: Vendors
  final List<String> _filters = ["All", "Attendees", "Organizers", "Vendors"];
  late final Stream<List<UserModel>> _usersStream;

  @override
  void initState() {
    super.initState();
    _usersStream = ref.read(firestoreServiceProvider).getAllUsers();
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

  // Show Change Role dialog
  void _showChangeRoleDialog(UserModel user) {
    UserRole selected = user.role;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.backgroundCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.glassWhite)),
              title: Text(
                "Change Role",
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Modify permissions for ${user.name}:", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    value: selected,
                    dropdownColor: AppColors.backgroundCard,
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
                ],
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("User role changed successfully!")),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                    }
                  },
                  child: const Text("Update Role"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Remove/Ban User Flow
  void _showRemoveUserDialog(UserModel user) {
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
              title: Text(
                "Remove / Ban User",
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.redAccent),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "WARNING: This will permanently delete the user's account document from Firestore. They will not be able to access their dashboard.",
                        style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: reasonController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: "Reason for removal",
                          hintText: "Enter at least 20 characters...",
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return "Reason is required";
                          if (val.trim().length < 20) return "Must be at least 20 characters";
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Note: This removes the Firestore document only. To fully block the user, also disable their account in Firebase Console → Authentication → Users → find by email → Disable.",
                        style: GoogleFonts.inter(color: Colors.white38, fontSize: 9),
                      ),
                    ],
                  ),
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
                          final reason = reasonController.text.trim();

                          try {
                            final firestore = ref.read(firestoreServiceProvider);

                            // Step 1: If organizer, soft delete events
                            if (user.role == UserRole.organizer) {
                              final events = await firestore.eventsCollection
                                  .where('organizerId', isEqualTo: user.id)
                                  .get();
                              for (final doc in events.docs) {
                                await doc.reference.update({
                                  'isRemoved': true,
                                  'removedReason': 'Organizer account removed by admin',
                                  'removedBy': adminUid,
                                  'removedAt': FieldValue.serverTimestamp(),
                                  'status': 'removed',
                                });
                              }
                            }

                            // Step 2: If vendor, soft delete listings
                            if (user.role == UserRole.vendor) {
                              final listings = await firestore.vendorsCollection
                                  .where('ownerId', isEqualTo: user.id)
                                  .get();
                              for (final doc in listings.docs) {
                                await doc.reference.update({
                                  'isRemoved': true,
                                  'removedReason': 'Vendor account removed by admin',
                                  'removedBy': adminUid,
                                  'removedAt': FieldValue.serverTimestamp(),
                                });
                              }
                            }

                            // Step 3: Hard delete user
                            await firestore.usersCollection.doc(user.id).delete();

                            // Step 4: Log action
                            await firestore.logAdminActivity(
                              'removed_user',
                              'user',
                              user.name,
                              adminUid,
                            );

                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("User ${user.name} has been removed from Planora."),
                                backgroundColor: AppColors.secondaryBrick,
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                          } finally {
                            setDialogState(() => isBanning = false);
                          }
                        },
                  child: isBanning
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("Ban / Remove"),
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search & Filter header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: "Search User Profile",
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: "Enter name or email address...",
                  ),
                ),
                const SizedBox(height: 12),
                _buildFilterChips(),
              ],
            ),
          ),

          // User listings Stream
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _usersStream,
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
                      'Could not load users.\n${snapshot.error}',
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

                final filtered = list.where((user) {
                  // Text search
                  final matchQuery = user.name.toLowerCase().contains(query) || user.email.toLowerCase().contains(query);
                  if (!matchQuery) return false;

                  // Chip filter
                  if (_activeFilterIndex == 0) return true; // All
                  if (_activeFilterIndex == 1) return user.role == UserRole.attendee;
                  if (_activeFilterIndex == 2) return user.role == UserRole.organizer;
                  if (_activeFilterIndex == 3) return user.role == UserRole.vendor;
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      "No profiles match search query.",
                      style: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    return _buildUserCard(user);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(UserModel user) {
    Color badgeColor;
    switch (user.role) {
      case UserRole.organizer:
        badgeColor = AppColors.primaryTeal;
        break;
      case UserRole.vendor:
        badgeColor = AppColors.secondaryBrick;
        break;
      case UserRole.admin:
        badgeColor = Colors.redAccent;
        break;
      case UserRole.attendee:
      default:
        badgeColor = Colors.grey;
        break;
    }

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
                // Avatar
                CircleAvatar(
                  radius: 22,
                  backgroundImage: user.profileImageUrl.isNotEmpty ? NetworkImage(user.profileImageUrl) : null,
                  backgroundColor: Colors.white10,
                  child: user.profileImageUrl.isEmpty
                      ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : 'P', style: const TextStyle(color: Colors.white70))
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
                          Text(
                            user.name,
                            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              user.role.name.toUpperCase(),
                              style: TextStyle(color: badgeColor, fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: GoogleFonts.inter(color: Colors.white38, fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.place_rounded, color: Colors.tealAccent, size: 10),
                          const SizedBox(width: 4),
                          Text(user.city, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                          const SizedBox(width: 12),
                          const Icon(Icons.calendar_today_rounded, color: Colors.tealAccent, size: 10),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('yyyy-MM-dd').format(user.createdAt),
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Three dot menu
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white54),
                  color: AppColors.backgroundCard,
                  onSelected: (val) {
                    if (val == 'profile') {
                      context.push('/admin/user/${user.id}');
                    } else if (val == 'role') {
                      _showChangeRoleDialog(user);
                    } else if (val == 'ban') {
                      _showRemoveUserDialog(user);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'profile',
                      child: Text("View Profile", style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                    const PopupMenuItem(
                      value: 'role',
                      child: Text("Change Role", style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                    const PopupMenuItem(
                      value: 'ban',
                      child: Text("Remove / Ban User", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
