import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class AdminEventsTab extends StatefulWidget {
  const AdminEventsTab({super.key});

  @override
  State<AdminEventsTab> createState() => _AdminEventsTabState();
}

class _AdminEventsTabState extends State<AdminEventsTab> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final List<String> _filters = [
    'All',
    'Active',
    'Draft',
    'Completed',
    'Cancelled',
    'Removed',
  ];

  late final Stream<List<EventModel>> _eventsStream;

  @override
  void initState() {
    super.initState();
    _eventsStream = FirestoreService().getAllEvents();
  }

  bool _matchesFilter(EventModel event) {
    if (_selectedFilter == 'All') return true;
    if (_selectedFilter == 'Removed') return event.isRemoved;
    if (event.isRemoved) return false;
    return event.status.name.toLowerCase() == _selectedFilter.toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                decoration: const InputDecoration(
                  labelText: 'Search Event Title',
                  hintText: 'Enter title or city...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final f = _filters[index];
                  final selected = _selectedFilter == f;
                  return FilterChip(
                    label: Text(
                      f,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: selected ? AppColors.primaryTealLight : Colors.white60,
                      ),
                    ),
                    selected: selected,
                    backgroundColor: AppColors.glassWhite,
                    selectedColor: AppColors.primaryTeal.withValues(alpha: 0.25),
                    side: const BorderSide(color: Colors.white10),
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<EventModel>>(
                stream: _eventsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryTealLight,
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load events.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    );
                  }

                  final allEvents = snapshot.data ?? [];
                  final filtered = allEvents.where((e) {
                    final matchSearch = _searchQuery.isEmpty ||
                        e.title.toLowerCase().contains(_searchQuery) ||
                        e.city.toLowerCase().contains(_searchQuery);
                    return matchSearch && _matchesFilter(e);
                  }).toList();

                  if (allEvents.isEmpty) {
                    return Center(
                      child: Text(
                        'No events in the platform yet.',
                        style: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
                      ),
                    );
                  }

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        'No events match this filter (${allEvents.length} total).',
                        style: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final event = filtered[index];
                      return _buildEventCard(context, event);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, EventModel event) {
    final isRemoved = event.isRemoved;
    final statusColor = isRemoved
        ? AppColors.secondaryBrick
        : switch (event.status) {
            EventStatus.active => Colors.teal,
            EventStatus.draft => Colors.grey,
            EventStatus.completed => Colors.blue,
            EventStatus.cancelled => Colors.red,
          };

    final totalRev =
        (event.ticketsSold * event.ticketPrice) + (event.vipSold * event.vipPrice);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.glassWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/admin/event-detail/${event.id}', extra: event),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 120,
              child: event.imageUrl.isNotEmpty
                  ? Image.network(
                      event.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isRemoved ? 'REMOVED' : event.status.name.toUpperCase(),
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, color: Colors.white54),
                        onSelected: (value) {
                          if (value == 'details') {
                            context.push('/admin/event-detail/${event.id}', extra: event);
                          } else if (value == 'remove') {
                            _showRemoveDialog(context, event);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'details',
                            child: Text('View Details'),
                          ),
                          if (!isRemoved)
                            const PopupMenuItem(
                              value: 'remove',
                              child: Text('Remove Event'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${event.venue}, ${event.city} • ${event.category.name}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  Text(
                    'Organizer: ${event.organizerName}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  const Divider(color: Colors.white12, height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tickets: ${event.ticketsSold + event.vipSold}/${event.totalCapacity + event.vipCapacity}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'PKR ${NumberFormat.decimalPattern().format(totalRev)}',
                        style: const TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return ColoredBox(
      color: Colors.teal.shade900.withValues(alpha: 0.2),
      child: const Center(
        child: Icon(Icons.image_not_supported_rounded, color: Colors.white24),
      ),
    );
  }

  void _showRemoveDialog(BuildContext context, EventModel event) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.backgroundCard,
            title: Text(
              'Remove Event',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: AppColors.secondaryBrick,
              ),
            ),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason for removal',
                  hintText: 'Reason for removal (min 20 chars)',
                ),
                maxLines: 3,
                validator: (v) {
                  if (v == null || v.trim().length < 20) {
                    return 'Please enter at least 20 characters';
                  }
                  return null;
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => isSubmitting = true);
                        final reason = reasonController.text.trim();
                        try {
                          final container = ProviderScope.containerOf(context);
                          final admin = container.read(currentUserProvider).value;
                          final firestore = container.read(firestoreServiceProvider);
                          await firestore.updateEvent(event.id, {
                            'status': 'removed',
                            'isRemoved': true,
                            'removedReason': reason,
                            'removedBy': admin?.id ?? '',
                            'removedAt': FieldValue.serverTimestamp(),
                          });
                          await firestore.sendNotificationToUser(
                            NotificationModel(
                              id: '',
                              userId: event.organizerId,
                              title: 'Your Event Was Removed',
                              body:
                                  'Your event "${event.title}" has been removed. Reason: $reason',
                              type: 'event_removed',
                              isRead: false,
                              createdAt: DateTime.now(),
                            ),
                          );
                          if (dialogContext.mounted) Navigator.pop(dialogContext);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Event removed. Organizer notified.'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed: $e')),
                            );
                          }
                        } finally {
                          setDialogState(() => isSubmitting = false);
                        }
                      },
                child: const Text('Remove'),
              ),
            ],
          );
        },
      ),
    );
  }
}
