import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vendors_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/teal_button.dart';

class OrganizersScreen extends ConsumerWidget {
  const OrganizersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organizersAsync = ref.watch(organizersProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hire an Event Organizer',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bring in a professional planner for weddings, concerts, launches and private celebrations.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
                sliver: organizersAsync.when(
                  loading: () => SliverList.separated(
                    itemCount: 4,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 14),
                    itemBuilder: (context, index) => Shimmer.fromColors(
                      baseColor: AppColors.glassWhite,
                      highlightColor: Colors.white.withValues(alpha: 0.16),
                      child: Container(
                        height: 148,
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  error: (error, stackTrace) => SliverToBoxAdapter(
                    child: _emptyState(context, 'Could not load organizers'),
                  ),
                  data: (organizers) {
                    if (organizers.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _emptyState(
                          context,
                          'No organizers available yet',
                        ),
                      );
                    }

                    return SliverList.separated(
                      itemCount: organizers.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        return _OrganizerCard(organizer: organizers[index])
                            .animate()
                            .fadeIn(duration: 260.ms)
                            .slideY(begin: 0.04);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, String text) {
    return GlassCard(
      child: Column(
        children: [
          const Icon(
            Icons.groups_2_outlined,
            color: AppColors.primaryTealLight,
            size: 46,
          ),
          const SizedBox(height: 12),
          Text(text, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _OrganizerCard extends StatelessWidget {
  const _OrganizerCard({required this.organizer});

  final UserModel organizer;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: organizer.profileImageUrl.isEmpty
                ? Container(
                    width: 76,
                    height: 76,
                    color: AppColors.primaryTeal.withValues(alpha: 0.18),
                    child: const Icon(Icons.person_rounded, size: 40),
                  )
                : CachedNetworkImage(
                    imageUrl: organizer.profileImageUrl,
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  organizer.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  organizer.city.isEmpty ? 'Pakistan' : organizer.city,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  organizer.bio.isEmpty
                      ? 'Professional Planora organizer available for custom event planning.'
                      : organizer.bio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: () => _showInquiryDialog(context, organizer),
                    child: const Text('View Profile'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInquiryDialog(BuildContext context, UserModel organizer) {
    showDialog<void>(
      context: context,
      builder: (_) => _OrganizerInquiryDialog(organizer: organizer),
    );
  }
}

class _OrganizerInquiryDialog extends ConsumerStatefulWidget {
  const _OrganizerInquiryDialog({required this.organizer});

  final UserModel organizer;

  @override
  ConsumerState<_OrganizerInquiryDialog> createState() =>
      _OrganizerInquiryDialogState();
}

class _OrganizerInquiryDialogState
    extends ConsumerState<_OrganizerInquiryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _eventTypeController = TextEditingController();
  final _messageController = TextEditingController();
  DateTime? _selectedDate;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _eventTypeController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(18),
      child: GlassCard(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.organizer.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Send an event planning inquiry',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  validator: Validators.validateName,
                  decoration: const InputDecoration(labelText: 'Your Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: Validators.validatePhone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _eventTypeController,
                  validator: (value) =>
                      Validators.validateRequired(value, 'Event type'),
                  decoration: const InputDecoration(labelText: 'Event Type'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _selectedDate == null
                        ? 'Select Event Date'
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
                  text: 'Submit Inquiry',
                  isLoading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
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
      initialDate: DateTime.now().add(const Duration(days: 14)),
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
      await ref.read(firestoreServiceProvider).createOrganizerInquiry({
        'organizerId': widget.organizer.id,
        'organizerName': widget.organizer.name,
        'clientId': authUser?.uid ?? '',
        'clientName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'eventType': _eventTypeController.text.trim(),
        'date': _selectedDate,
        'message': _messageController.text.trim(),
      });

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inquiry sent to organizer')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not send inquiry')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
