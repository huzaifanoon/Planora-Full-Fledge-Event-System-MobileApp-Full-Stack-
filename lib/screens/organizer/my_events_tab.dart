import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import 'event_management_screen.dart';

class MyEventsTab extends ConsumerStatefulWidget {
  const MyEventsTab({super.key});

  @override
  ConsumerState<MyEventsTab> createState() => _MyEventsTabState();
}

class _MyEventsTabState extends ConsumerState<MyEventsTab> {
  int _activeFilterIndex = 0; // 0: All, 1: Active, 2: Draft, 3: Completed

  final List<String> _filterOptions = ["All", "Active", "Draft", "Completed"];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) {
      return const Center(child: Text("Access Denied. Please sign in."));
    }

    final eventsStream = ref.watch(firestoreServiceProvider).getOrganizerEvents(user.id);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.backgroundDark,
              Color(0xFF0F172A),
              AppColors.backgroundDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "My Events",
                      style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Manage your organizers' listings, tickets, and bookings",
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),

              // Filter Horizonal chips
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filterOptions.length,
                  itemBuilder: (context, index) {
                    final selected = _activeFilterIndex == index;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: ChoiceChip(
                        selected: selected,
                        label: Text(_filterOptions[index]),
                        selectedColor: AppColors.primaryTeal.withOpacity(0.25),
                        backgroundColor: AppColors.glassWhite,
                        side: BorderSide(
                          color: selected ? AppColors.primaryTealLight : Colors.white10,
                        ),
                        labelStyle: GoogleFonts.inter(
                          color: selected ? AppColors.primaryTealLight : Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() => _activeFilterIndex = index);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),

              // Stream of events
              Expanded(
                child: StreamBuilder<List<EventModel>>(
                  stream: eventsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "Failed to load events.",
                          style: GoogleFonts.inter(color: AppColors.error),
                        ),
                      );
                    }

                    final events = snapshot.data ?? [];

                    // Apply active status filters
                    final filteredEvents = events.where((e) {
                      if (_activeFilterIndex == 0) return true; // All
                      if (_activeFilterIndex == 1) return e.status == EventStatus.active;
                      if (_activeFilterIndex == 2) return e.status == EventStatus.draft;
                      if (_activeFilterIndex == 3) return e.status == EventStatus.completed;
                      return true;
                    }).toList();

                    if (filteredEvents.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: filteredEvents.length,
                      itemBuilder: (context, index) {
                        final event = filteredEvents[index];
                        final isDraft = event.status == EventStatus.draft;

                        if (isDraft) {
                          // Swipe-to-delete for draft events
                          return Dismissible(
                            key: Key(event.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (dir) => _confirmDeleteDialog(event.title),
                            onDismissed: (_) async {
                              await ref.read(firestoreServiceProvider).deleteEvent(event.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Draft event deleted.")),
                              );
                            },
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.only(right: 20),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(
                                color: Colors.red.shade900.withOpacity(0.4),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                              ),
                              child: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent, size: 28),
                            ),
                            child: _buildEventCard(event),
                          );
                        }

                        return _buildEventCard(event);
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

  Future<bool?> _confirmDeleteDialog(String title) {
    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.backgroundCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.glassWhite),
          ),
          title: Text(
            "Delete Draft",
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          content: Text(
            "Are you sure you want to permanently delete draft event \"$title\"?",
            style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Delete", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEventCard(EventModel event) {
    Color statusColor;
    switch (event.status) {
      case EventStatus.active:
        statusColor = Colors.teal;
        break;
      case EventStatus.draft:
        statusColor = Colors.grey;
        break;
      case EventStatus.completed:
        statusColor = Colors.blue;
        break;
      case EventStatus.cancelled:
        statusColor = Colors.red;
        break;
    }

    final totalRevenue = (event.ticketsSold * event.ticketPrice) + (event.vipSold * event.vipPrice);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventManagementScreen(event: event),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.glassWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Banner cover image
                  Stack(
                    children: [
                      event.imageUrl.isNotEmpty
                          ? Image.network(event.imageUrl, height: 140, width: double.infinity, fit: BoxFit.cover)
                          : Container(
                              height: 140,
                              color: Colors.teal.shade900.withOpacity(0.3),
                              child: const Center(
                                child: Icon(Icons.event_seat_rounded, color: Colors.tealAccent, size: 48),
                              ),
                            ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Color(0x47000000), blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Text(
                            event.status.name.toUpperCase(),
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  // Text details
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded, color: Colors.tealAccent, size: 12),
                            const SizedBox(width: 6),
                            Text(
                              event.formattedDate,
                              style: GoogleFonts.inter(color: Colors.white60, fontSize: 11),
                            ),
                            const SizedBox(width: 14),
                            const Icon(Icons.place_rounded, color: Colors.tealAccent, size: 12),
                            const SizedBox(width: 6),
                            Text(
                              event.city,
                              style: GoogleFonts.inter(color: Colors.white60, fontSize: 11),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Tickets Sold",
                                  style: GoogleFonts.inter(color: Colors.white38, fontSize: 10),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${event.ticketsSold + event.vipSold} / ${event.totalCapacity + event.vipCapacity}",
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "Total Revenue",
                                  style: GoogleFonts.inter(color: Colors.white38, fontSize: 10),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "PKR ${NumberFormat.decimalPattern().format(totalRevenue)}",
                                  style: GoogleFonts.outfit(color: Colors.tealAccent, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_note_rounded, size: 48, color: Colors.white30),
          const SizedBox(height: 12),
          Text(
            "No events matched this filter.",
            style: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
