import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/teal_button.dart';

class EventDetailScreen extends ConsumerWidget {
  final String eventId;
  final EventModel? initialEvent;

  const EventDetailScreen({
    super.key,
    required this.eventId,
    this.initialEvent,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (eventId.isEmpty) {
      return _buildScaffold(
        context: context,
        title: 'Event',
        body: const Center(
          child: Text('Invalid event.', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final firestore = ref.watch(firestoreServiceProvider);

    return StreamBuilder<EventModel?>(
      stream: firestore.getEventStream(eventId),
      initialData: initialEvent,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && snapshot.data == null) {
          return _buildScaffold(
            context: context,
            title: initialEvent?.title ?? 'Event',
            body: const Center(
              child: CircularProgressIndicator(color: AppColors.primaryTealLight),
            ),
          );
        }

        if (snapshot.hasError) {
          return _buildScaffold(
            context: context,
            title: initialEvent?.title ?? 'Event',
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
          );
        }

        final event = snapshot.data;
        if (event == null) {
          return _buildScaffold(
            context: context,
            title: initialEvent?.title ?? 'Event',
            body: const Center(
              child: Text('Event not found.', style: TextStyle(color: Colors.white)),
            ),
          );
        }

        return _buildEventContent(context, event);
      },
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required String title,
    required Widget body,
  }) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          title,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: body,
    );
  }

  Widget _buildEventContent(BuildContext context, EventModel event) {
    final dateFormat = DateFormat('MMM dd, yyyy • h:mm a');

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          event.title,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: event.imageUrl.isNotEmpty
                          ? Image.network(
                              event.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _bannerPlaceholder(),
                            )
                          : _bannerPlaceholder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTeal.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryTeal.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          event.category.name.toUpperCase(),
                          style: GoogleFonts.inter(
                            color: AppColors.primaryTealLight,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        'PKR ${event.ticketPrice.toStringAsFixed(0)}',
                        style: GoogleFonts.outfit(
                          color: AppColors.primaryTealLight,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    event.title,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.calendar_month_rounded, color: AppColors.primaryTealLight),
                              const SizedBox(height: 8),
                              Text('Date & Time', style: GoogleFonts.inter(color: Colors.white54, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                dateFormat.format(event.date),
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_rounded, color: AppColors.primaryTealLight),
                              const SizedBox(height: 8),
                              Text('Location', style: GoogleFonts.inter(color: Colors.white54, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                event.venue,
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'About Event',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    event.description,
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            decoration: BoxDecoration(
              color: AppColors.backgroundDark,
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
            ),
            child: SafeArea(
              top: false,
              child: TealButton(
                text: 'Buy Ticket Now',
                onPressed: () => context.push('/attendee/purchase', extra: event),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerPlaceholder() {
    return Container(
      color: Colors.teal.shade900.withValues(alpha: 0.3),
      child: const Center(
        child: Icon(Icons.event_seat_rounded, color: Colors.tealAccent, size: 48),
      ),
    );
  }
}
