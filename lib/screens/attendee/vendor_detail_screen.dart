import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../config/app_colors.dart';
import '../../models/booking_model.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import '../../utils/validators.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/teal_button.dart';
import '../../widgets/vendor_card.dart';

class VendorDetailScreen extends ConsumerWidget {
  const VendorDetailScreen({required this.vendor, super.key});

  final VendorModel vendor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = NumberFormat.decimalPattern('en_PK');
    final color = vendorCategoryColor(vendor.category);

    return Scaffold(
      appBar: AppBar(title: const Text('Vendor Details')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: color.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Icon(
                        vendorCategoryIcon(vendor.category),
                        color: color,
                        size: 34,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vendor.name,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${vendorCategoryLabel(vendor.category)} • ${vendor.city}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.05),
              const SizedBox(height: 18),
              _portfolio(context),
              const SizedBox(height: 18),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(context, 'Rating & Reviews'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ...List.generate(5, (index) {
                          return Icon(
                            index < vendor.rating.round()
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: Colors.amber,
                          );
                        }),
                        const SizedBox(width: 10),
                        Text(
                          '${vendor.rating.toStringAsFixed(1)} average • ${vendor.reviewCount} reviews',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(context, 'About'),
                    const SizedBox(height: 10),
                    Text(
                      vendor.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle(context, 'Services'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: vendor.services
                          .map(
                            (service) => Chip(
                              label: Text(service),
                              backgroundColor: AppColors.glassWhite,
                              side: const BorderSide(color: Color(0x33FFFFFF)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(context, 'Pricing'),
                    const SizedBox(height: 10),
                    Text(
                      'PKR ${currency.format(vendor.priceRange.min.round())} - ${currency.format(vendor.priceRange.max.round())}',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppColors.primaryTealLight,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Includes consultation, planning support, coordination, and service setup based on package selection.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(context, 'Availability'),
                    const SizedBox(height: 12),
                    Row(
                      children: List.generate(7, (index) {
                        final date = DateTime.now().add(Duration(days: index));
                        final active = vendor.isAvailable && index != 2;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.success.withValues(alpha: 0.12)
                                  : AppColors.error.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(DateFormat('EEE').format(date)),
                                const SizedBox(height: 4),
                                Text('${date.day}'),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GlassCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.phone_outlined,
                        label: vendor.phone,
                        onTap: () =>
                            _copyContact(context, vendor.phone, 'Phone copied'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.email_outlined,
                        label: vendor.email,
                        onTap: () =>
                            _copyContact(context, vendor.email, 'Email copied'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.secondaryBrick,
                        AppColors.secondaryBrickLight,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ElevatedButton(
                    onPressed: () => _showBookingDialog(context, ref),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Request Booking'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _portfolio(BuildContext context) {
    if (vendor.portfolioImages.isEmpty) {
      return GlassCard(
        child: Row(
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Text(
              'No portfolio images yet',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: vendor.portfolioImages.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final image = vendor.portfolioImages[index];
          return GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(
                backgroundColor: Colors.transparent,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: CachedNetworkImage(imageUrl: image, fit: BoxFit.cover),
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: CachedNetworkImage(
                imageUrl: image,
                width: 220,
                height: 140,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    Container(color: AppColors.glassWhite),
                errorWidget: (context, url, error) => Container(
                  width: 220,
                  color: AppColors.glassWhite,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
    );
  }

  void _copyContact(BuildContext context, String value, String message) {
    if (value.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: value));
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showBookingDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (_) => _BookingDialog(vendor: vendor, ref: ref),
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: FittedBox(child: Text(label.isEmpty ? 'Not provided' : label)),
    );
  }
}

class _BookingDialog extends StatefulWidget {
  const _BookingDialog({required this.vendor, required this.ref});

  final VendorModel vendor;
  final WidgetRef ref;

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _eventController = TextEditingController();
  final _messageController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedEventId;
  String? _selectedEventTitle;
  Stream<List<EventModel>>? _organizerEventsStream;
  bool _loading = false;

  @override
  void dispose() {
    _eventController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  bool get _isOrganizer {
    final user = widget.ref.read(currentUserProvider).value;
    return user?.role == UserRole.organizer;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.ref.watch(currentUserProvider).value;
    if (_isOrganizer && user != null) {
      _organizerEventsStream ??=
          widget.ref.read(firestoreServiceProvider).getOrganizerEvents(user.id);
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: GlassCard(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Request Booking',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              if (_isOrganizer && _organizerEventsStream != null)
                StreamBuilder<List<EventModel>>(
                  stream: _organizerEventsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(
                          color: AppColors.primaryTealLight,
                        ),
                      );
                    }
                    final events = snapshot.data ?? [];
                    if (events.isEmpty) {
                      return Text(
                        'Create an event first, then book a vendor for it.',
                        style: Theme.of(context).textTheme.bodySmall,
                      );
                    }
                    return DropdownButtonFormField<String>(
                      value: _selectedEventId,
                      decoration: const InputDecoration(labelText: 'Select Your Event'),
                      items: events
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.id,
                              child: Text(e.title),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        final event = events.firstWhere((e) => e.id == val);
                        setState(() {
                          _selectedEventId = val;
                          _selectedEventTitle = event.title;
                        });
                      },
                      validator: (val) =>
                          val == null ? 'Please select an event' : null,
                    );
                  },
                )
              else
                TextFormField(
                  controller: _eventController,
                  validator: (value) =>
                      Validators.validateRequired(value, 'Event name'),
                  decoration: const InputDecoration(labelText: 'Event Name'),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  _selectedDate == null
                      ? 'Select Date'
                      : DateFormat('d MMM y').format(_selectedDate!),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _messageController,
                minLines: 3,
                maxLines: 5,
                validator: (value) =>
                    Validators.validateRequired(value, 'Message'),
                decoration: const InputDecoration(labelText: 'Message'),
              ),
              const SizedBox(height: 18),
              TealButton(
                text: 'Submit Request',
                isLoading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      initialDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an event date')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final authUser = FirebaseAuth.instance.currentUser;
      final user = authUser == null
          ? null
          : await widget.ref
                .read(firestoreServiceProvider)
                .getUser(authUser.uid)
                .first;
      final eventId = _isOrganizer ? (_selectedEventId ?? '') : '';
      final eventName = _isOrganizer
          ? (_selectedEventTitle ?? '')
          : _eventController.text.trim();

      if (_isOrganizer && eventId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an event')),
        );
        setState(() => _loading = false);
        return;
      }

      final booking = BookingModel(
        id: const Uuid().v4(),
        vendorId: widget.vendor.id,
        vendorName: widget.vendor.name,
        clientId: authUser?.uid ?? '',
        clientName: user?.name ?? authUser?.displayName ?? 'Planora Guest',
        eventId: eventId,
        eventName: eventName,
        date: _selectedDate!,
        amount: widget.vendor.priceRange.min,
        status: BookingStatus.pending,
        message: _messageController.text.trim(),
        createdAt: DateTime.now(),
      );

      await widget.ref.read(firestoreServiceProvider).createBooking(booking);
      await AnalyticsService.logBookingMade(widget.vendor.id);

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Booking request sent')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send booking request')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
