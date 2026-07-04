import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/analytics_service.dart';
import '../../utils/media_permissions.dart';
import '../../utils/validators.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _bioController;
  String? _selectedCity;

  // State flags
  bool _isUploadingImage = false;
  bool _isSavingProfile = false;
  bool _initialized = false;

  // Stats values
  int _eventsCount = 0;
  double _totalRevenue = 0.0;
  int _listingsCount = 0;
  int _bookingsCount = 0;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _bioController = TextEditingController();

    // Log screen view to Analytics
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService.logScreenView('profile');
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _initFields(UserModel user) {
    if (_initialized) return;
    _nameController.text = user.name;
    _phoneController.text = user.phone;
    _bioController.text = user.bio;
    _selectedCity = user.city.isEmpty ? null : user.city;
    _initialized = true;

    // Load role-specific analytics and stats
    if (user.role == UserRole.organizer) {
      _loadOrganizerStats(user.id);
    } else if (user.role == UserRole.vendor) {
      _loadVendorStats(user.id);
    }
  }

  Future<void> _loadOrganizerStats(String organizerId) async {
    try {
      final analytics = await ref.read(firestoreServiceProvider).getOrganizerAnalytics(organizerId);
      setState(() {
        _eventsCount = analytics['totalEvents'] as int? ?? 0;
        _totalRevenue = (analytics['totalRevenue'] as num? ?? 0.0).toDouble();
      });
    } catch (_) {}
  }

  Future<void> _loadVendorStats(String ownerId) async {
    // List to owner listings stream and count listings/bookings
    ref.read(firestoreServiceProvider).getOwnerListings(ownerId).listen((listings) {
      if (!mounted) return;
      setState(() {
        _listingsCount = listings.length;
      });

      // Sum all bookings for each listing
      int totalBookings = 0;
      for (final listing in listings) {
        ref.read(firestoreServiceProvider).getVendorBookings(listing.id).first.then((bookings) {
          if (!mounted) return;
          totalBookings += bookings.length;
          setState(() {
            _bookingsCount = totalBookings;
          });
        });
      }
    });
  }

  // Pick Profile Image Flow
  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context); // Close bottom sheet
    
    final granted = await requestMediaPermission(source);
    if (!granted) {
      _showErrorSnackBar("Permission to access ${source == ImageSource.camera ? 'camera' : 'gallery'} is required.");
      return;
    }

    try {
      setState(() => _isUploadingImage = true);

      XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile == null) {
        setState(() => _isUploadingImage = false);
        return;
      }

      File file = File(pickedFile.path);
      final sizeInBytes = file.lengthSync();

      // Compress if > 2MB using image quality settings of picker
      if (sizeInBytes > 2 * 1024 * 1024) {
        final compressedFile = await _picker.pickImage(
          source: source,
          imageQuality: 60,
          maxWidth: 1080,
          maxHeight: 1080,
        );
        if (compressedFile != null) {
          file = File(compressedFile.path);
        }
      }

      final uid = ref.read(authServiceProvider).getCurrentUser()?.uid;
      if (uid == null) throw Exception("User session missing.");

      // Upload to Firebase Storage
      final downloadUrl = await ref.read(storageServiceProvider).uploadProfileImage(uid, file);

      // Update Firestore user document
      await ref.read(firestoreServiceProvider).updateUser(uid, {'profileImageUrl': downloadUrl});

      _showSuccessSnackBar("Profile picture updated successfully!");
    } catch (e) {
      _showErrorSnackBar("Failed to upload image. Please try again.");
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.backgroundDark.withOpacity(0.9),
                border: const Border(
                  top: BorderSide(color: AppColors.glassWhite, width: 1.5),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Choose Profile Picture",
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPickerOption(
                        icon: Icons.camera_alt_rounded,
                        label: "Camera",
                        onTap: () => _pickImage(ImageSource.camera),
                      ),
                      _buildPickerOption(
                        icon: Icons.photo_library_rounded,
                        label: "Gallery",
                        onTap: () => _pickImage(ImageSource.gallery),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPickerOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 110,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.glassWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primaryTealLight, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Save profile info to Firestore
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSavingProfile = true);

    try {
      final uid = ref.read(authServiceProvider).getCurrentUser()?.uid;
      if (uid == null) throw Exception("User session missing.");

      final updateData = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _selectedCity ?? '',
        'bio': _bioController.text.trim(),
      };

      await ref.read(firestoreServiceProvider).updateUser(uid, updateData);
      _showSuccessSnackBar("Profile information updated!");
    } catch (e) {
      _showErrorSnackBar("Failed to save changes. Please try again.");
    } finally {
      setState(() => _isSavingProfile = false);
    }
  }

  // Bottom Sheet for changing password
  void _showChangePasswordSheet() {
    final formKey = GlobalKey<FormState>();
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isUpdatingPassword = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDark.withOpacity(0.95),
                      border: const Border(
                        top: BorderSide(color: AppColors.glassWhite, width: 1.5),
                      ),
                    ),
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            "Change Password",
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Current Password Field
                          TextFormField(
                            controller: currentPasswordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: "Current Password",
                              prefixIcon: Icon(Icons.lock_outline_rounded),
                            ),
                            validator: (val) => Validators.validateRequired(val, "Current password"),
                          ),
                          const SizedBox(height: 16),
                          // New Password Field
                          TextFormField(
                            controller: newPasswordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: "New Password",
                              prefixIcon: Icon(Icons.lock_open_rounded),
                            ),
                            validator: Validators.validatePassword,
                          ),
                          const SizedBox(height: 16),
                          // Confirm Password Field
                          TextFormField(
                            controller: confirmPasswordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: "Confirm New Password",
                              prefixIcon: Icon(Icons.lock_reset_rounded),
                            ),
                            validator: (val) {
                              if (val != newPasswordController.text) {
                                return "Passwords do not match";
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: isUpdatingPassword
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) return;
                                    setSheetState(() => isUpdatingPassword = true);

                                    try {
                                      await ref.read(authServiceProvider).updatePassword(
                                            currentPasswordController.text,
                                            newPasswordController.text,
                                          );
                                      Navigator.pop(context);
                                      _showSuccessSnackBar("Password updated successfully!");
                                    } catch (e) {
                                      _showErrorSnackBar(
                                        e.toString().replaceAll("AuthServiceException: ", ""),
                                      );
                                    } finally {
                                      setSheetState(() => isUpdatingPassword = false);
                                    }
                                  },
                            child: isUpdatingPassword
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text("Update Password"),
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
  }

  // Sign out flow with dialog
  Future<void> _signOutFlow() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return _buildConfirmDialog(
          title: "Sign Out",
          content: "Are you sure you want to log out of Planora?",
          confirmText: "Sign Out",
          isDangerous: true,
        );
      },
    );

    if (confirm == true) {
      await ref.read(authServiceProvider).signOut();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }

  // Double confirmation delete account flow
  Future<void> _deleteAccountFlow() async {
    final confirm1 = await showDialog<bool>(
      context: context,
      builder: (context) {
        return _buildConfirmDialog(
          title: "Delete Account",
          content: "This action is permanent and cannot be undone. All your bookings, listings, and event data will be completely deleted.",
          confirmText: "Delete Permanently",
          isDangerous: true,
        );
      },
    );

    if (confirm1 == true) {
      if (!mounted) return;
      final confirm2 = await showDialog<bool>(
        context: context,
        builder: (context) {
          return _buildConfirmDialog(
            title: "Are you absolutely sure?",
            content: "Please confirm once more. You will lose access to this profile forever.",
            confirmText: "Yes, Delete Forever",
            isDangerous: true,
          );
        },
      );

      if (confirm2 == true) {
        try {
          await ref.read(authServiceProvider).deleteAccount();
          _showSuccessSnackBar("Your account has been deleted.");
        } catch (e) {
          _showErrorSnackBar("Failed to delete account. Please try signing in again first.");
        }
      }
    }
  }

  Widget _buildConfirmDialog({
    required String title,
    required String content,
    required String confirmText,
    required bool isDangerous,
  }) {
    return AlertDialog(
      backgroundColor: AppColors.backgroundCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.glassWhite),
      ),
      title: Text(
        title,
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        content,
        style: GoogleFonts.inter(
          color: AppColors.textSecondary,
          fontSize: 14,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            "Cancel",
            style: GoogleFonts.inter(color: Colors.white70),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isDangerous ? AppColors.secondaryBrick : AppColors.primaryTeal,
            minimumSize: const Size(100, 36),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            confirmText,
            style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // SnackBar Helpers
  void _showSuccessSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
            const SizedBox(width: 8),
            Text(msg),
          ],
        ),
        backgroundColor: AppColors.backgroundCard,
      ),
    );
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
            const SizedBox(width: 8),
            Text(msg),
          ],
        ),
        backgroundColor: AppColors.backgroundCard,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsyncValue = ref.watch(currentUserProvider);

    return Scaffold(
      body: userAsyncValue.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text("Profile data not found."));
          }
          _initFields(user);

          return Stack(
            children: [
              // Beautiful Custom Ambient Background
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.backgroundDark,
                      Color(0xFF0A1523),
                      AppColors.backgroundDark,
                    ],
                  ),
                ),
              ),

              // Floating glowing orb behind the top content
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryTeal.withOpacity(0.12),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                    child: Container(),
                  ),
                ),
              ),

              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Back Button
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Profile Image with ring & camera overlay
                        Center(
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primaryTealLight,
                                    width: 3.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryTeal.withOpacity(0.3),
                                      blurRadius: 16,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 64,
                                  backgroundColor: AppColors.backgroundCard,
                                  backgroundImage: user.profileImageUrl.isNotEmpty
                                      ? NetworkImage(user.profileImageUrl)
                                      : null,
                                  child: user.profileImageUrl.isEmpty
                                      ? const Icon(Icons.person_rounded, size: 64, color: Colors.white54)
                                      : null,
                                ),
                              ),
                              if (_isUploadingImage)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black45,
                                    ),
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primaryTealLight,
                                      ),
                                    ),
                                  ),
                                ),
                              // Camera Edit Overlay Button
                              Positioned(
                                bottom: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: _isUploadingImage ? null : _showImagePickerOptions,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primaryTeal,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black38,
                                          blurRadius: 6,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Name + Role Badge
                        Center(
                          child: Column(
                            children: [
                              Text(
                                user.name,
                                style: GoogleFonts.outfit(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildRoleBadge(user.role),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // City + Join Date Text
                        Center(
                          child: Text(
                            "${user.city.isNotEmpty ? user.city : 'Pakistan'}  •  Joined ${DateFormat('MMMM yyyy').format(user.createdAt)}",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Stats Quick Section (Conditional)
                        if (user.role == UserRole.organizer || user.role == UserRole.vendor) ...[
                          _buildQuickStats(user.role),
                          const SizedBox(height: 24),
                        ],

                        // Edit Profile Form Section
                        _buildSectionHeader("Edit Profile"),
                        _buildGlassCard(
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: "Full Name",
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: Validators.validateName,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: "Phone Number",
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                                validator: Validators.validatePhone,
                              ),
                              const SizedBox(height: 16),
                              // City Dropdown
                              DropdownButtonFormField<String>(
                                value: _selectedCity,
                                dropdownColor: AppColors.backgroundCard,
                                decoration: const InputDecoration(
                                  labelText: "City",
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                ),
                                items: ['Islamabad', 'Rawalpindi', 'Lahore', 'Karachi', 'Peshawar', 'Multan', 'Faisalabad', 'Quetta', 'Sialkot']
                                    .map((city) => DropdownMenuItem(
                                          value: city,
                                          child: Text(
                                            city,
                                            style: GoogleFonts.inter(color: Colors.white),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (val) {
                                  setState(() => _selectedCity = val);
                                },
                                validator: (val) => Validators.validateRequired(val, "City"),
                              ),
                              const SizedBox(height: 16),
                              // Bio textarea
                              TextFormField(
                                controller: _bioController,
                                maxLines: 3,
                                maxLength: 200,
                                decoration: const InputDecoration(
                                  labelText: "Bio",
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 30.0),
                                    child: Icon(Icons.edit_note_rounded),
                                  ),
                                  alignLabelWithHint: true,
                                ),
                                style: GoogleFonts.inter(fontSize: 14),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _isSavingProfile ? null : _saveProfile,
                                child: _isSavingProfile
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text("Save Changes"),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Security Section
                        _buildSectionHeader("Security & Settings"),
                        _buildGlassCard(
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.lock_outline_rounded, color: Colors.white70),
                                title: Text(
                                  "Change Password",
                                  style: GoogleFonts.inter(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                                contentPadding: EdgeInsets.zero,
                                onTap: _showChangePasswordSheet,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Danger Zone Sign Out & Delete
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondaryBrick,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _signOutFlow,
                          child: const Text("Sign Out"),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: GestureDetector(
                            onTap: _deleteAccountFlow,
                            child: Text(
                              "Delete Account permanently",
                              style: GoogleFonts.inter(
                                color: Colors.red.shade400,
                                decoration: TextDecoration.underline,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // App Version small text
                        Center(
                          child: Text(
                            "Planora v1.0.0 (GenZ Build)",
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.white30,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primaryTealLight),
        ),
        error: (err, stack) => Center(
          child: Text(
            "An error occurred loading profile data.",
            style: GoogleFonts.inter(color: AppColors.error),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 10.0),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.tealAccent.shade400,
        ),
      ),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.glassWhite.withOpacity(0.08),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildRoleBadge(UserRole role) {
    Color badgeColor;
    String badgeText;

    switch (role) {
      case UserRole.organizer:
        badgeColor = AppColors.primaryTeal;
        badgeText = "ORGANIZER";
        break;
      case UserRole.vendor:
        badgeColor = AppColors.secondaryBrick;
        badgeText = "VENDOR LISTING";
        break;
      case UserRole.attendee:
      default:
        badgeColor = Colors.grey.shade700;
        badgeText = "ATTENDEE";
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        badgeText,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildQuickStats(UserRole role) {
    final isOrganizer = role == UserRole.organizer;

    return Row(
      children: [
        Expanded(
          child: _buildGlassCard(
            child: Column(
              children: [
                Text(
                  isOrganizer ? "My Events" : "My Listings",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isOrganizer ? "$_eventsCount" : "$_listingsCount",
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildGlassCard(
            child: Column(
              children: [
                Text(
                  isOrganizer ? "Total Revenue" : "Total Bookings",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isOrganizer ? "PKR ${NumberFormat.compact().format(_totalRevenue)}" : "$_bookingsCount",
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: isOrganizer ? Colors.tealAccent : Colors.amber,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
