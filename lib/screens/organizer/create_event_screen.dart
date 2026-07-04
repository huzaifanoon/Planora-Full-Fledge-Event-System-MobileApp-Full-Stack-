import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/analytics_service.dart';
import '../../utils/media_permissions.dart';
import '../../utils/validators.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  int _currentStep = 0;
  final int _totalSteps = 5;
  bool _isPublishing = false;

  // Form Keys for individual steps
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  // Form Field Values
  // Step 1
  final _titleController = TextEditingController();
  EventCategory _selectedCategory = EventCategory.wedding;
  final _descriptionController = TextEditingController();
  final _tagController = TextEditingController();
  final List<String> _tags = [];

  // Step 2
  DateTime? _startDate;
  DateTime? _endDate;
  final _venueController = TextEditingController();
  final _addressController = TextEditingController();
  String _selectedCity = 'Islamabad';
  final _mapsLinkController = TextEditingController();

  // Step 3
  final _capacityController = TextEditingController();
  final _priceController = TextEditingController();
  final _vipCapacityController = TextEditingController();
  final _vipPriceController = TextEditingController();

  // Step 4
  File? _bannerImage;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _venueController.dispose();
    _addressController.dispose();
    _mapsLinkController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    _vipCapacityController.dispose();
    _vipPriceController.dispose();
    super.dispose();
  }

  // Stepper helper
  void _nextStep() {
    if (_currentStep == 0 && !_step1Key.currentState!.validate()) return;
    if (_currentStep == 1 && !_step2Key.currentState!.validate()) return;
    if (_currentStep == 2 && !_step3Key.currentState!.validate()) return;
    if (_currentStep == 3 && _bannerImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please pick a banner image for your event.")),
      );
      return;
    }

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  // Image Picking
  Future<void> _pickImage() async {
    final granted = await requestMediaPermission(ImageSource.gallery);
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gallery permission is required to pick an image.')),
      );
      return;
    }

    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1920,
    );
    if (file != null) {
      setState(() {
        _bannerImage = File(file.path);
      });
    }
  }

  // Parse maps link coordinate or default
  (double, double) _parseCoordinates() {
    final text = _mapsLinkController.text.trim();
    if (text.isEmpty) return (33.6844, 73.0479); // Islamabad default
    try {
      final reg = RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)');
      final match = reg.firstMatch(text);
      if (match != null && match.groupCount >= 2) {
        return (double.parse(match.group(1)!), double.parse(match.group(2)!));
      }
    } catch (_) {}
    return (33.6844, 73.0479);
  }

  // Submit / Publish event
  Future<void> _publishEvent({required bool isDraft}) async {
    setState(() => _isPublishing = true);

    try {
      final user = ref.read(currentUserProvider).value;
      if (user == null) throw Exception("User session missing.");

      final firestore = ref.read(firestoreServiceProvider);
      final storage = ref.read(storageServiceProvider);

      // 1. Generate temp doc id for Storage path
      final docRef = firestore.eventsCollection.doc();
      final eventId = docRef.id;

      // 2. Upload image banner
      String bannerUrl = '';
      if (_bannerImage != null) {
        bannerUrl = await storage.uploadEventImage(eventId, _bannerImage!);
      }

      final coords = _parseCoordinates();

      // 3. Construct EventModel
      final event = EventModel(
        id: eventId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        organizerId: user.id,
        organizerName: user.name,
        category: _selectedCategory,
        date: _startDate ?? DateTime.now().add(const Duration(days: 1)),
        endDate: _endDate,
        venue: _venueController.text.trim(),
        city: _selectedCity,
        address: _addressController.text.trim(),
        ticketPrice: double.tryParse(_priceController.text) ?? 0.0,
        vipPrice: double.tryParse(_vipPriceController.text) ?? 0.0,
        totalCapacity: int.tryParse(_capacityController.text) ?? 0,
        vipCapacity: int.tryParse(_vipCapacityController.text) ?? 0,
        ticketsSold: 0,
        vipSold: 0,
        imageUrl: bannerUrl,
        tags: _tags,
        status: isDraft ? EventStatus.draft : EventStatus.active,
        vendorIds: const [],
        sponsorIds: const [],
        isRemoved: false,
        createdAt: DateTime.now(),
        latitude: coords.$1,
        longitude: coords.$2,
      );

      // 4. Save doc to Cloud Firestore
      await firestore.createEvent(event);

      // 5. Log Analytics Custom Event
      await AnalyticsService.logEventCreated(event.id, event.title);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isDraft ? "Event draft saved!" : "Event published successfully! 🎉"),
          backgroundColor: Colors.teal,
        ),
      );

      // 6. Reset Step & Form inputs
      setState(() {
        _currentStep = 0;
        _bannerImage = null;
        _tags.clear();
      });
      _titleController.clear();
      _descriptionController.clear();
      _venueController.clear();
      _addressController.clear();
      _capacityController.clear();
      _priceController.clear();
      _vipCapacityController.clear();
      _vipPriceController.clear();
      _mapsLinkController.clear();

      // Navigate or switch index context.

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to publish: $e")),
      );
    } finally {
      setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.backgroundDark,
                  Color(0xFF0C1322),
                  AppColors.backgroundDark,
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header / Stepper Progress
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Create Event",
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStepperProgress(),
                    ],
                  ),
                ),
                
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: _buildCurrentStepForm(),
                  ),
                ),

                // Stepper Buttons bottom bar
                _buildStepperButtons(),
              ],
            ),
          ),

          if (_isPublishing)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Stepper Header Progress Tracker
  Widget _buildStepperProgress() {
    return Row(
      children: List.generate(_totalSteps, (index) {
        final isActive = index <= _currentStep;
        final isCurrent = index == _currentStep;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? AppColors.primaryTeal : Colors.white10,
                  border: Border.all(
                    color: isCurrent ? AppColors.primaryTealLight : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    "${index + 1}",
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.white : Colors.white38,
                    ),
                  ),
                ),
              ),
              if (index < _totalSteps - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: index < _currentStep ? AppColors.primaryTeal : Colors.white10,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  // Current forms mapper
  Widget _buildCurrentStepForm() {
    switch (_currentStep) {
      case 0:
        return _buildStep1BasicInfo();
      case 1:
        return _buildStep2DateVenue();
      case 2:
        return _buildStep3TicketsCapacity();
      case 3:
        return _buildStep4ImagePicker();
      case 4:
      default:
        return _buildStep5ReviewPublish();
    }
  }

  // Step 1: Basic Info
  Widget _buildStep1BasicInfo() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader("Basic Information", "Fill out display title and event Category"),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: "Event Title",
              prefixIcon: Icon(Icons.title_rounded),
            ),
            validator: (val) => Validators.validateRequired(val, "Event Title"),
          ),
          const SizedBox(height: 16),
          // Category Selector Dropdown
          DropdownButtonFormField<EventCategory>(
            value: _selectedCategory,
            dropdownColor: AppColors.backgroundCard,
            decoration: const InputDecoration(
              labelText: "Category",
              prefixIcon: Icon(Icons.category_rounded),
            ),
            items: EventCategory.values.map((cat) {
              return DropdownMenuItem(
                value: cat,
                child: Text(
                  cat.name.toUpperCase(),
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedCategory = val);
              }
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Event Description",
              prefixIcon: Padding(
                padding: EdgeInsets.only(bottom: 50.0),
                child: Icon(Icons.description_outlined),
              ),
              alignLabelWithHint: true,
            ),
            validator: (val) {
              if (val!.trim().isEmpty) return "Description is required";
              if (val.trim().length < 50) return "Must be at least 50 characters";
              return null;
            },
          ),
          const SizedBox(height: 16),
          // Chip Tags Input
          TextFormField(
            controller: _tagController,
            decoration: InputDecoration(
              labelText: "Add Tags (Press enter/space to add)",
              prefixIcon: const Icon(Icons.tag_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primaryTealLight),
                onPressed: () {
                  final text = _tagController.text.trim();
                  if (text.isNotEmpty) {
                    setState(() {
                      _tags.add(text);
                      _tagController.clear();
                    });
                  }
                },
              ),
            ),
            onFieldSubmitted: (text) {
              final val = text.trim();
              if (val.isNotEmpty) {
                setState(() {
                  _tags.add(val);
                  _tagController.clear();
                });
              }
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: _tags.map((tag) => Chip(
              label: Text(tag),
              backgroundColor: AppColors.primaryTeal.withOpacity(0.2),
              side: const BorderSide(color: AppColors.glassWhite),
              deleteIcon: const Icon(Icons.cancel, size: 14),
              onDeleted: () {
                setState(() {
                  _tags.remove(tag);
                });
              },
            )).toList(),
          ),
        ],
      ),
    );
  }

  // Step 2: Date & Venue
  Widget _buildStep2DateVenue() {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader("Date & Logistics", "Set the event timing, venue details, and maps coordinates"),
          const SizedBox(height: 16),
          // Start Date picker
          GestureDetector(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime.now().add(const Duration(days: 1)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                setState(() => _startDate = date);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.glassWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _startDate == null
                        ? "Event Start Date (Tap to pick)"
                        : "Start: ${DateFormat('d MMMM yyyy').format(_startDate!)}",
                    style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                  ),
                  const Icon(Icons.calendar_month_rounded, color: Colors.white54),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // End Date Picker
          GestureDetector(
            onTap: () async {
              if (_startDate == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Pick start date first.")),
                );
                return;
              }
              final date = await showDatePicker(
                context: context,
                initialDate: _startDate!.add(const Duration(days: 1)),
                firstDate: _startDate!,
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                if (date.isBefore(_startDate!)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("End date must be after start date.")),
                  );
                  return;
                }
                setState(() => _endDate = date);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.glassWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _endDate == null
                        ? "Event End Date (Optional)"
                        : "End: ${DateFormat('d MMMM yyyy').format(_endDate!)}",
                    style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                  ),
                  const Icon(Icons.calendar_today_outlined, color: Colors.white54),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _venueController,
            decoration: const InputDecoration(
              labelText: "Venue Name",
              prefixIcon: Icon(Icons.place_rounded),
            ),
            validator: (val) => Validators.validateRequired(val, "Venue"),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _addressController,
            decoration: const InputDecoration(
              labelText: "Address",
              prefixIcon: Icon(Icons.map_rounded),
            ),
            validator: (val) => Validators.validateRequired(val, "Address"),
          ),
          const SizedBox(height: 16),
          // City Selection Dropdown
          DropdownButtonFormField<String>(
            value: _selectedCity,
            dropdownColor: AppColors.backgroundCard,
            decoration: const InputDecoration(
              labelText: "City",
              prefixIcon: Icon(Icons.location_city_rounded),
            ),
            items: ['Islamabad', 'Rawalpindi', 'Lahore', 'Karachi', 'Peshawar', 'Multan', 'Faisalabad', 'Quetta', 'Sialkot']
                .map((city) => DropdownMenuItem(
                      value: city,
                      child: Text(
                        city,
                        style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                      ),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedCity = val);
              }
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _mapsLinkController,
            decoration: const InputDecoration(
              labelText: "Google Maps Link (Optional)",
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
        ],
      ),
    );
  }

  // Step 3: Tickets & Capacity
  Widget _buildStep3TicketsCapacity() {
    return Form(
      key: _step3Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader("Capacity & Pricing", "Configure general admission tickets and optional VIP seating tiers"),
          const SizedBox(height: 16),
          TextFormField(
            controller: _capacityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "Total Capacity",
              prefixIcon: Icon(Icons.people_alt_rounded),
            ),
            validator: Validators.validateEventCapacity,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "General Ticket Price (PKR)",
              prefixIcon: Icon(Icons.money_rounded),
            ),
            validator: Validators.validatePrice,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _vipCapacityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "VIP Seating Capacity (Optional)",
              prefixIcon: Icon(Icons.star_rounded),
            ),
            validator: (val) {
              if (val!.trim().isEmpty) return null;
              final vip = int.tryParse(val);
              final total = int.tryParse(_capacityController.text);
              if (vip == null || vip < 0) return "Enter a valid positive number";
              if (total != null && vip >= total) return "VIP capacity must be less than total";
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _vipPriceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "VIP Ticket Price (PKR)",
              prefixIcon: Icon(Icons.star_border_purple500_rounded),
            ),
            validator: (val) {
              final hasVip = _vipCapacityController.text.trim().isNotEmpty &&
                  (int.tryParse(_vipCapacityController.text) ?? 0) > 0;
              if (hasVip) {
                return Validators.validatePrice(val);
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // Step 4: Banner Image picker
  Widget _buildStep4ImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Cover Banner", "Select an eye-catching event cover display image"),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              color: AppColors.glassWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: _bannerImage == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, color: AppColors.primaryTealLight, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        "Upload Event Image Banner",
                        style: GoogleFonts.inter(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Supported: JPG, JPEG, PNG • Limit: 2MB",
                        style: GoogleFonts.inter(color: Colors.white30, fontSize: 11),
                      ),
                    ],
                  )
                : Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.file(_bannerImage!, width: double.infinity, height: 220, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: GestureDetector(
                          onTap: () => setState(() => _bannerImage = null),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  // Step 5: Review & Publish summary
  Widget _buildStep5ReviewPublish() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Review Proposal", "Review all entered information before locking and publishing to Planora"),
        const SizedBox(height: 20),
        _buildReviewCard(
          title: "General info",
          details: [
            ("Title", _titleController.text),
            ("Category", _selectedCategory.name.toUpperCase()),
            ("Description", _descriptionController.text),
            ("Tags", _tags.isEmpty ? "None" : _tags.join(", ")),
          ],
        ),
        const SizedBox(height: 16),
        _buildReviewCard(
          title: "Date & Logistics",
          details: [
            ("Start Timing", _startDate != null ? DateFormat('d MMM yyyy').format(_startDate!) : 'N/A'),
            ("End Timing", _endDate != null ? DateFormat('d MMM yyyy').format(_endDate!) : 'N/A'),
            ("Venue", _venueController.text),
            ("Address", "${_addressController.text}, $_selectedCity"),
          ],
        ),
        const SizedBox(height: 16),
        _buildReviewCard(
          title: "Tickets & Tiers",
          details: [
            ("General Capacity", _capacityController.text),
            ("Ticket Price", "PKR ${_priceController.text}"),
            ("VIP Capacity", _vipCapacityController.text.isEmpty ? "0" : _vipCapacityController.text),
            ("VIP Price", _vipPriceController.text.isEmpty ? "N/A" : "PKR ${_vipPriceController.text}"),
          ],
        ),
        if (_bannerImage != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(_bannerImage!, height: 160, width: double.infinity, fit: BoxFit.cover),
          ),
        ],
      ],
    );
  }

  Widget _buildReviewCard({required String title, required List<(String, String)> details}) {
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.tealAccent,
                ),
              ),
              const Divider(color: Colors.white12, height: 16),
              ...details.map((pair) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 100,
                          child: Text(
                            pair.$1,
                            style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            pair.$2,
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader(String stepTitle, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stepTitle,
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildStepperButtons() {
    final isLast = _currentStep == _totalSteps - 1;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.backgroundDark,
        border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back Button
          if (_currentStep > 0)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.glassWhite,
                foregroundColor: Colors.white,
                minimumSize: const Size(100, 48),
              ),
              onPressed: _prevStep,
              child: const Text("Back"),
            )
          else
            const SizedBox(width: 100),
          
          // Action button (Draft / Publish)
          Row(
            children: [
              if (isLast)
                TextButton(
                  onPressed: () => _publishEvent(isDraft: true),
                  child: Text(
                    "Save Draft",
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  minimumSize: const Size(140, 48),
                ),
                onPressed: isLast ? () => _publishEvent(isDraft: false) : _nextStep,
                child: Text(isLast ? "Publish" : "Next"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
