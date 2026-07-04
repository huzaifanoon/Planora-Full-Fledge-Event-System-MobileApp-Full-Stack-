import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';

class AdminEventDetailScreen extends ConsumerStatefulWidget {
  final EventModel event;
  const AdminEventDetailScreen({super.key, required this.event});

  @override
  ConsumerState<AdminEventDetailScreen> createState() => _AdminEventDetailScreenState();
}

class _AdminEventDetailScreenState extends ConsumerState<AdminEventDetailScreen> {
  void _removeEvent(EventModel event) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final reasonText = reasonController.text.trim();
            final messagePreview = 'Your event "${event.title}" has been removed from Planora. '
                'Reason: ${reasonText.isEmpty ? '[Enter reason below...]' : reasonText} '
                'If you believe this is an error, contact support.';

            return AlertDialog(
              backgroundColor: AppColors.backgroundCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.glassWhite),
              ),
              title: Text('Remove Event', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.redAccent)),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Reason for removal (min 20 chars)'),
                      validator: (val) => (val?.trim().length ?? 0) < 20 ? 'Must be 20+ chars' : null,
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Text(messagePreview, style: const TextStyle(color: Colors.white38, fontSize: 9)),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
                            await firestore.updateEvent(event.id, {
                              'status': 'removed',
                              'isRemoved': true,
                              'removedReason': reason,
                              'removedBy': adminUid,
                              'removedAt': FieldValue.serverTimestamp(),
                            });

                            await firestore.sendNotificationToUser(NotificationModel(
                              id: '',
                              userId: event.organizerId,
                              title: 'Your Event Was Removed',
                              body: 'Your event "${event.title}" has been removed from Planora. Reason: $reason.',
                              type: 'event_removed',
                              isRead: false,
                              createdAt: DateTime.now(),
                            ));

                            await firestore.logAdminActivity('removed_event', 'event', event.title, adminUid);

                            if (mounted) Navigator.pop(context); // Dialog
                            if (mounted) Navigator.pop(context); // Screen

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Event removed successfully.')),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                          } finally {
                            setDialogState(() => isSubmitting = false);
                          }
                        },
                  child: const Text('Remove'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _restoreEvent(EventModel event) async {
    final admin = ref.read(currentUserProvider).value;
    final adminUid = admin?.id ?? '';

    try {
      final firestore = ref.read(firestoreServiceProvider);
      await firestore.updateEvent(event.id, {
        'status': 'active',
        'isRemoved': false,
        'removedReason': FieldValue.delete(),
        'removedBy': FieldValue.delete(),
        'removedAt': FieldValue.delete(),
      });

      await firestore.sendNotificationToUser(NotificationModel(
        id: '',
        userId: event.organizerId,
        title: 'Your Event Has Been Restored',
        body: 'Good news! Your event "${event.title}" has been reviewed and restored to the Planora platform.',
        type: 'general',
        isRead: false,
        createdAt: DateTime.now(),
      ));

      await firestore.logAdminActivity('restored_event', 'event', event.title, adminUid);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event restored. Organizer notified.'), backgroundColor: Colors.teal),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to restore: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final ticketsStream = firestore.getEventTickets(widget.event.id);
    final eventStream = firestore.getEventStream(widget.event.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        title: Text('Event Details', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: StreamBuilder<EventModel?>(
        stream: eventStream,
        initialData: widget.event,
        builder: (context, snapshot) {
          final event = snapshot.data;
          if (event == null) {
            return const Center(child: Text('Event Details Unavailable.'));
          }

          final isRemoved = event.toJson()['isRemoved'] == true || event.status.name == 'removed';
          final totalRev = (event.ticketsSold * event.ticketPrice) + (event.vipSold * event.vipPrice);

          return Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.backgroundDark, Color(0xFF0F1626), AppColors.backgroundDark],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    // Scrollable content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Banner
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: event.imageUrl.isNotEmpty
                                  ? Image.network(event.imageUrl, height: 160, width: double.infinity, fit: BoxFit.cover)
                                  : Container(
                                      height: 160,
                                      color: Colors.teal.shade900.withOpacity(0.2),
                                      child: const Icon(Icons.event, size: 48, color: Colors.white24),
                                    ),
                            ),
                            const SizedBox(height: 20),

                            // Event details glass card
                            _buildGlassCard(
                              child: Column(
                                children: [
                                  _buildRow(Icons.title_rounded, 'Event Title', event.title),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.category_outlined, 'Category', event.category.name.toUpperCase()),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.place_outlined, 'Venue', '${event.venue}, ${event.city}'),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.calendar_month_rounded, 'Date', event.formattedDate),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.person_outline_rounded, 'Organizer', event.organizerName),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Revenue breakdown
                            Text('Revenue Aggregations', style: GoogleFonts.outfit(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            _buildGlassCard(
                              child: Column(
                                children: [
                                  _buildRow(Icons.confirmation_number_outlined, 'General Ticket Revenue', 'PKR ${NumberFormat.decimalPattern().format(event.ticketsSold * event.ticketPrice)}'),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.star_border_purple500_rounded, 'VIP Ticket Revenue', 'PKR ${NumberFormat.decimalPattern().format(event.vipSold * event.vipPrice)}'),
                                  const Divider(color: Colors.white10),
                                  _buildRow(Icons.monetization_on_outlined, 'Total Revenue', 'PKR ${NumberFormat.decimalPattern().format(totalRev)}'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Attendees
                            Text('Attendee Transactions', style: GoogleFonts.outfit(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            StreamBuilder<List<TicketModel>>(
                              stream: ticketsStream,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                                }
                                if (snapshot.hasError) {
                                  return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
                                }
                                final tickets = snapshot.data ?? [];
                                if (tickets.isEmpty) {
                                  return _buildGlassCard(
                                    child: const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(12),
                                        child: Text('No ticket sold.', style: TextStyle(color: Colors.white38, fontSize: 11)),
                                      ),
                                    ),
                                  );
                                }
                                return _buildGlassCard(
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: tickets.length,
                                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                                    itemBuilder: (context, i) {
                                      final t = tickets[i];
                                      return Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(t.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                              Text('Qty: ${t.quantity} • ${t.type.name.toUpperCase()}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                                            ],
                                          ),
                                          Text('PKR ${t.totalAmount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                                        ],
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom action bar
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.backgroundDark,
                        border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
                      ),
                      child: Row(
                        children: [
                          if (isRemoved)
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                                icon: const Icon(Icons.restore_page_rounded),
                                label: const Text('Restore Event'),
                                onPressed: () => _restoreEvent(event),
                              ),
                            )
                          else
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
                                icon: const Icon(Icons.delete_sweep_rounded),
                                label: const Text('Remove Event'),
                                onPressed: () => _removeEvent(event),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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

  Widget _buildRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryTealLight, size: 16),
          const SizedBox(width: 12),
          Text(label, style: GoogleFonts.inter(color: Colors.white38, fontSize: 12)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
