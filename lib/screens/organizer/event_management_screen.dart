import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import '../../utils/validators.dart';

class EventManagementScreen extends ConsumerStatefulWidget {
  final EventModel event;
  const EventManagementScreen({super.key, required this.event});

  @override
  ConsumerState<EventManagementScreen> createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends ConsumerState<EventManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Stream<EventModel?> _eventStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final firestore = ref.read(firestoreServiceProvider);
    _eventStream = firestore.getEventStream(widget.event.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService.logScreenView('event_management_${widget.event.id}');
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Show dynamic status changer bottom sheet
  void _showStatusChangerSheet(EventModel event) {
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
                color: AppColors.backgroundDark.withOpacity(0.95),
                border: const Border(top: BorderSide(color: AppColors.glassWhite, width: 1.5)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Change Event Status",
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  ...EventStatus.values.map((status) {
                    final isCurrent = event.status == status;
                    return ListTile(
                      title: Text(
                        status.name.toUpperCase(),
                        style: GoogleFonts.inter(
                          color: isCurrent ? AppColors.primaryTealLight : Colors.white70,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      trailing: isCurrent ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryTealLight) : null,
                      onTap: () async {
                        try {
                          await ref.read(firestoreServiceProvider).updateEvent(event.id, {'status': status.name});
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Event marked as ${status.name.toUpperCase()}")),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update status: $e")));
                        }
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Show bottom sheet to edit event details
  void _showEditEventSheet(EventModel event) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: event.title);
    final descController = TextEditingController(text: event.description);
    final venueController = TextEditingController(text: event.venue);
    final addrController = TextEditingController(text: event.address);
    final priceController = TextEditingController(text: event.ticketPrice.toStringAsFixed(0));
    final vipPriceController = TextEditingController(text: event.vipPrice.toStringAsFixed(0));

    bool isUpdating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                      border: const Border(top: BorderSide(color: AppColors.glassWhite, width: 1.5)),
                    ),
                    child: Form(
                      key: formKey,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              "Edit Event Details",
                              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: titleController,
                              decoration: const InputDecoration(labelText: "Event Title"),
                              validator: (val) => Validators.validateRequired(val, "Title"),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: descController,
                              maxLines: 3,
                              decoration: const InputDecoration(labelText: "Description"),
                              validator: (val) {
                                final text = val?.trim() ?? '';
                                if (text.length < 50) return 'Must be 50+ chars';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: venueController,
                              decoration: const InputDecoration(labelText: "Venue"),
                              validator: (val) => Validators.validateRequired(val, "Venue"),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: addrController,
                              decoration: const InputDecoration(labelText: "Address"),
                              validator: (val) => Validators.validateRequired(val, "Address"),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: priceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: "General Price (PKR)"),
                                    validator: Validators.validatePrice,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: vipPriceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: "VIP Price (PKR)"),
                                    validator: Validators.validatePrice,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: isUpdating
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) return;
                                      setSheetState(() => isUpdating = true);

                                      try {
                                        await ref.read(firestoreServiceProvider).updateEvent(event.id, {
                                          'title': titleController.text.trim(),
                                          'description': descController.text.trim(),
                                          'venue': venueController.text.trim(),
                                          'address': addrController.text.trim(),
                                          'ticketPrice': double.parse(priceController.text),
                                          'vipPrice': double.parse(vipPriceController.text),
                                        });
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text("Event updated successfully!")),
                                        );
                                      } catch (e) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
                                      } finally {
                                        setSheetState(() => isUpdating = false);
                                      }
                                    },
                              child: isUpdating
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text("Save Changes"),
                            ),
                          ],
                        ),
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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EventModel?>(
      stream: _eventStream,
      initialData: widget.event,
      builder: (context, snapshot) {
        final event = snapshot.data;
        if (event == null) {
          return const Scaffold(body: Center(child: Text("Event does not exist.")));
        }

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.backgroundDark,
            title: Text(
              event.title,
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.primaryTealLight,
              labelColor: AppColors.primaryTealLight,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              tabs: const [
                Tab(icon: Icon(Icons.info_outline_rounded, size: 20), text: "Overview"),
                Tab(icon: Icon(Icons.confirmation_number_outlined, size: 20), text: "Tickets"),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(event),
              _buildTicketsTab(event),
            ],
          ),
        );
      },
    );
  }

  // 1. Overview Tab
  Widget _buildOverviewTab(EventModel event) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.backgroundDark, AppColors.backgroundCard],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: event.imageUrl.isNotEmpty
                  ? Image.network(event.imageUrl, height: 180, width: double.infinity, fit: BoxFit.cover)
                  : Container(height: 180, color: Colors.teal.shade900.withOpacity(0.2), child: const Icon(Icons.event_seat_rounded, color: Colors.tealAccent, size: 48)),
            ),
            const SizedBox(height: 20),

            // Metadata card
            _buildGlassCard(
              child: Column(
                children: [
                  _buildDetailRow(Icons.category_rounded, "Category", event.category.name.toUpperCase()),
                  const Divider(color: Colors.white10),
                  _buildDetailRow(Icons.calendar_month_rounded, "Date", event.formattedDate),
                  const Divider(color: Colors.white10),
                  _buildDetailRow(Icons.place_rounded, "Venue", event.venue),
                  const Divider(color: Colors.white10),
                  _buildDetailRow(Icons.pin_drop_rounded, "Address", "${event.address}, ${event.city}"),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Description
            _buildGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("About Event", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.tealAccent)),
                  const SizedBox(height: 8),
                  Text(event.description, style: GoogleFonts.inter(color: Colors.white70, fontSize: 12, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action row buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.glassWhite, foregroundColor: Colors.white),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text("Edit details"),
                    onPressed: () => _showEditEventSheet(event),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text("Status changer"),
                    onPressed: () => _showStatusChangerSheet(event),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryTealLight, size: 18),
          const SizedBox(width: 12),
          Text(label, style: GoogleFonts.inter(color: Colors.white38, fontSize: 12)),
          const Spacer(),
          Text(value, style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // 2. Tickets Tab
  Widget _buildTicketsTab(EventModel event) {
    final ticketsStream = ref.read(firestoreServiceProvider).getEventTickets(event.id);

    return Container(
      color: AppColors.backgroundDark,
      child: StreamBuilder<List<TicketModel>>(
        stream: ticketsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }
          final tickets = snapshot.data ?? [];

          final totalSold = tickets.fold<int>(0, (sum, t) => sum + t.quantity);
          final totalRev = tickets.fold<double>(0.0, (sum, t) => sum + t.totalAmount);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Metrics grid
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard("Sold Tiers", "$totalSold / ${event.totalCapacity + event.vipCapacity}", Icons.confirmation_number_outlined),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard("Tickets Revenue", "PKR ${NumberFormat.compact().format(totalRev)}", Icons.monetization_on_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Chart card
                Text("Sales progress", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.tealAccent, fontSize: 14)),
                const SizedBox(height: 12),
                _buildTicketsBarChart(tickets),
                const SizedBox(height: 24),

                // List of purchases
                Text("Recent Purchases", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                const SizedBox(height: 12),
                if (tickets.isEmpty)
                  _buildEmptyState("No ticket purchases yet.")
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: tickets.length,
                    itemBuilder: (context, index) {
                      final t = tickets[index];
                      return ListTile(
                        leading: const CircleAvatar(backgroundColor: Colors.white10, child: Icon(Icons.person_rounded, color: Colors.tealAccent)),
                        title: Text(t.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text("Qty: ${t.quantity} • ${t.type.name.toUpperCase()}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        trailing: Text("PKR ${t.totalAmount.toStringAsFixed(0)}", style: const TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTicketsBarChart(List<TicketModel> tickets) {
    if (tickets.isEmpty) {
      return Container(height: 150, alignment: Alignment.center, child: const Text("No transaction plots."));
    }
    // Aggregate by ticket type
    int generalCount = 0;
    int vipCount = 0;
    for (final t in tickets) {
      if (t.type == TicketType.vip) {
        vipCount += t.quantity;
      } else {
        generalCount += t.quantity;
      }
    }

    return Container(
      height: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.glassWhite, borderRadius: BorderRadius.circular(20)),
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            show: true,
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  if (val == 0) return const Text("General", style: TextStyle(color: Colors.white60, fontSize: 10));
                  if (val == 1) return const Text("VIP", style: TextStyle(color: Colors.white60, fontSize: 10));
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: generalCount.toDouble(), color: AppColors.primaryTealLight, width: 24)]),
            BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: vipCount.toDouble(), color: AppColors.secondaryBrickLight, width: 24)]),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
              Icon(icon, color: AppColors.primaryTealLight, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined, color: Colors.white30, size: 36),
            const SizedBox(height: 10),
            Text(text, style: GoogleFonts.inter(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
