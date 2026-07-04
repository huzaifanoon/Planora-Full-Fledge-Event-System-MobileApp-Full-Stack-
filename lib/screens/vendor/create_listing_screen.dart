import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../config/app_colors.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart'; // provides storageServiceProvider
import '../../utils/media_permissions.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_overlay.dart';

class CreateListingScreen extends ConsumerStatefulWidget {
  final VendorModel? vendor;
  const CreateListingScreen({this.vendor, super.key});

  @override
  ConsumerState<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _serviceController = TextEditingController();
  final _phoneController = TextEditingController();

  VendorCategory _selectedCategory = VendorCategory.venue;
  String _selectedCity = 'Karachi';
  bool _isAvailable = true;
  List<String> _services = [];
  
  // Images
  final List<String> _existingUrls = [];
  final List<File> _localImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  final List<String> _cities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Multan',
    'Faisalabad',
    'Quetta',
    'Sialkot'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.vendor != null) {
      final v = widget.vendor!;
      _nameController.text = v.name;
      _descriptionController.text = v.description;
      _minPriceController.text = v.priceRange.min.toStringAsFixed(0);
      _maxPriceController.text = v.priceRange.max.toStringAsFixed(0);
      _phoneController.text = v.phone;
      _selectedCategory = v.category;
      if (_cities.contains(v.city)) {
        _selectedCity = v.city;
      }
      _isAvailable = v.isAvailable;
      _services = List.from(v.services);
      _existingUrls.addAll(v.portfolioImages);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _serviceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    HapticFeedback.lightImpact();
    if ((_existingUrls.length + _localImages.length) >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can add up to 5 portfolio images.')),
      );
      return;
    }

    final granted = await requestMediaPermission(ImageSource.gallery);
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gallery permission is required to pick an image.')),
      );
      return;
    }

    try {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (pickedFile != null) {
        setState(() {
          _localImages.add(File(pickedFile.path));
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  void _removeExistingImage(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _existingUrls.removeAt(index);
    });
  }

  void _removeLocalImage(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _localImages.removeAt(index);
    });
  }

  void _addService() {
    HapticFeedback.lightImpact();
    final text = _serviceController.text.trim();
    if (text.isNotEmpty) {
      if (!_services.contains(text)) {
        setState(() {
          _services.add(text);
          _serviceController.clear();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Service already added.')),
        );
      }
    }
  }

  void _removeService(String service) {
    HapticFeedback.lightImpact();
    setState(() {
      _services.remove(service);
    });
  }

  Future<void> _saveListing() async {
    HapticFeedback.mediumImpact();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Min/Max price verification
    final minPrice = double.tryParse(_minPriceController.text.trim()) ?? 0;
    final maxPrice = double.tryParse(_maxPriceController.text.trim()) ?? 0;

    if (maxPrice <= minPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum price must be greater than minimum price.')),
      );
      return;
    }

    if (_services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one service offered.')),
      );
      return;
    }

    if (_existingUrls.isEmpty && _localImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload at least one portfolio image.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = ref.read(currentUserProvider).value;
      if (user == null) {
        throw Exception('User profile not available. Please log in.');
      }

      final firestore = ref.read(firestoreServiceProvider);
      final storage = ref.read(storageServiceProvider);

      // Generate or retrieve the vendor ID
      final vendorId = widget.vendor?.id ?? FirebaseFirestore.instance.collection('vendors').doc().id;

      // Upload local images
      final List<String> uploadedUrls = [];
      for (final imageFile in _localImages) {
        final url = await storage.uploadVendorPortfolioImage(vendorId, imageFile);
        uploadedUrls.add(url);
      }

      // Combine existing URLs and new uploaded URLs
      final allPortfolioImages = [..._existingUrls, ...uploadedUrls];

      final newVendor = VendorModel(
        id: vendorId,
        name: _nameController.text.trim(),
        ownerId: user.id,
        category: _selectedCategory,
        description: _descriptionController.text.trim(),
        priceRange: PriceRange(min: minPrice, max: maxPrice),
        city: _selectedCity,
        phone: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : user.phone,
        email: user.email,
        portfolioImages: allPortfolioImages,
        rating: widget.vendor?.rating ?? 5.0,
        reviewCount: widget.vendor?.reviewCount ?? 0,
        isAvailable: _isAvailable,
        services: _services,
        createdAt: widget.vendor?.createdAt ?? DateTime.now(),
      );

      await firestore.createVendor(newVendor);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.vendor != null ? 'Listing updated successfully!' : 'Listing created successfully!',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.vendor != null ? 'Edit Service' : 'Add Service';

    return LoadingOverlay(
      isLoading: _isLoading,
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          backgroundColor: AppColors.backgroundDark,
          title: Text(
            titleText,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context);
            },
          ),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Form section card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Service Details',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Name Field
                            TextFormField(
                              controller: _nameController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Service Name',
                                labelStyle: const TextStyle(color: Colors.white54),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                errorStyle: const TextStyle(color: AppColors.error),
                              ),
                              validator: (val) => Validators.validateRequired(val, 'Service Name'),
                            ),
                            const SizedBox(height: 16),

                            // Phone Field
                            TextFormField(
                              controller: _phoneController,
                              style: const TextStyle(color: Colors.white),
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'Contact Phone Number (Optional)',
                                labelStyle: const TextStyle(color: Colors.white54),
                                hintText: 'Uses account phone number if empty',
                                enabledBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                errorStyle: const TextStyle(color: AppColors.error),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Category Dropdown
                            DropdownButtonFormField<VendorCategory>(
                              value: _selectedCategory,
                              dropdownColor: AppColors.backgroundCard,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Category',
                                labelStyle: const TextStyle(color: Colors.white54),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: VendorCategory.values.map((cat) {
                                return DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat.name.toUpperCase()),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedCategory = val;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // City Dropdown
                            DropdownButtonFormField<String>(
                              value: _selectedCity,
                              dropdownColor: AppColors.backgroundCard,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'City Location',
                                labelStyle: const TextStyle(color: Colors.white54),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _cities.map((city) {
                                return DropdownMenuItem(
                                  value: city,
                                  child: Text(city),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedCity = val;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // Description
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 4,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Service Description',
                                labelStyle: const TextStyle(color: Colors.white54),
                                helperText: 'Provide at least 30 characters detailing your service.',
                                helperStyle: const TextStyle(color: Colors.white30),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                errorStyle: const TextStyle(color: AppColors.error),
                              ),
                              validator: (val) {
                                final input = val?.trim() ?? '';
                                if (input.isEmpty) {
                                  return 'Description is required';
                                }
                                if (input.length < 30) {
                                  return 'Must be at least 30 characters';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Price range card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pricing range',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _minPriceController,
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      labelText: 'Min Price (PKR)',
                                      labelStyle: const TextStyle(color: Colors.white54),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: Colors.white24),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      errorStyle: const TextStyle(color: AppColors.error),
                                    ),
                                    validator: Validators.validatePrice,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _maxPriceController,
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      labelText: 'Max Price (PKR)',
                                      labelStyle: const TextStyle(color: Colors.white54),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: Colors.white24),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      errorStyle: const TextStyle(color: AppColors.error),
                                    ),
                                    validator: Validators.validatePrice,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Services offered chips card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Offered Services / Features',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _serviceController,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      labelText: 'Add feature (e.g. Quad Camera, Buffet)',
                                      labelStyle: const TextStyle(color: Colors.white54),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: Colors.white24),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: const BorderSide(color: AppColors.primaryTealLight),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onFieldSubmitted: (_) => _addService(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  onPressed: _addService,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.primaryTeal,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  icon: const Icon(Icons.add_rounded),
                                ),
                              ],
                            ),
                            if (_services.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _services.map((srv) {
                                  return Chip(
                                    label: Text(
                                      srv,
                                      style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
                                    ),
                                    backgroundColor: AppColors.primaryTeal.withValues(alpha: 0.25),
                                    side: const BorderSide(color: AppColors.primaryTealLight, width: 0.5),
                                    deleteIcon: const Icon(Icons.close_rounded, size: 14, color: Colors.white70),
                                    onDeleted: () => _removeService(srv),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Portfolio Images Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Portfolio Images (Up to 5)',
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${_existingUrls.length + _localImages.length}/5',
                                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Grid of images
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                              itemCount: (_existingUrls.length + _localImages.length) + 1,
                              itemBuilder: (context, index) {
                                final totalImageCount = _existingUrls.length + _localImages.length;
                                if (index == totalImageCount) {
                                  // Button to add
                                  return InkWell(
                                    onTap: _pickImage,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.05),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.white24),
                                      ),
                                      child: const Icon(Icons.add_a_photo_outlined, color: Colors.white54),
                                    ),
                                  );
                                }

                                if (index < _existingUrls.length) {
                                  // Existing remote URL image
                                  final url = _existingUrls[index];
                                  return Stack(
                                    children: [
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.network(
                                            url,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              color: Colors.white10,
                                              child: const Icon(Icons.broken_image, color: Colors.white24),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: InkWell(
                                          onTap: () => _removeExistingImage(index),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.redAccent),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                } else {
                                  // Local file image
                                  final localIndex = index - _existingUrls.length;
                                  final file = _localImages[localIndex];
                                  return Stack(
                                    children: [
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.file(
                                            file,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: InkWell(
                                          onTap: () => _removeLocalImage(localIndex),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.redAccent),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Availability Switch card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Available for bookings',
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Turn off to temporarily hide this service listing',
                                  style: GoogleFonts.inter(
                                    color: Colors.white38,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _isAvailable,
                              activeColor: AppColors.primaryTealLight,
                              onChanged: (val) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _isAvailable = val;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Save Button
                      ElevatedButton(
                        onPressed: _saveListing,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryTeal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shadowColor: AppColors.primaryTeal.withValues(alpha: 0.35),
                          elevation: 8,
                        ),
                        child: Text(
                          'Save Listing',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
