import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/event_model.dart';
import '../../models/sponsor_request_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import 'organizer_home_screen.dart'; // To get context for tabs if needed
import 'event_management_screen.dart';
import '../../widgets/sponsor_request_sheet.dart';

class OrganizerDashboardTab extends ConsumerStatefulWidget {
  const OrganizerDashboardTab({super.key});

  @override
  ConsumerState<OrganizerDashboardTab> createState() => _OrganizerDashboardTabState();
}

class _OrganizerDashboardTabState extends ConsumerState<OrganizerDashboardTab> {
  bool _isLoading = true;
  bool _loadStarted = false;
  String? _loadError;
  Map<String, dynamic> _analytics = {};
  List<EventModel> _recentEvents = [];
  List<SponsorRequestModel> _pendingSponsors = [];
  List<FlSpot> _chartData = [];
  List<String> _chartMonths = [];

  Future<void> _loadDashboardData(UserModel user) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final firestore = ref.read(firestoreServiceProvider);

      final analyticsData = await firestore.getOrganizerAnalytics(user.id);
      final eventsList = await firestore.getOrganizerEvents(user.id).first;
      final recent = eventsList.take(3).toList();

      final sponsorsList =
          await firestore.getOrganizerSponsorRequests(user.id).first;
      final pending = sponsorsList
          .where((req) => req.status == SponsorRequestStatus.pending)
          .toList();

      final now = DateTime.now();
      final revenueThisMonth =
          (analyticsData['revenueThisMonth'] as num?)?.toDouble() ?? 0.0;
      final spots = <FlSpot>[];
      final months = <String>[];

      for (int i = 5; i >= 0; i--) {
        final monthDate = DateTime(now.year, now.month - i, 1);
        months.add(DateFormat('MMM').format(monthDate));
        spots.add(
          FlSpot(
            (5 - i).toDouble(),
            i == 5 ? revenueThisMonth : 0,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _analytics = analyticsData;
          _recentEvents = recent;
          _pendingSponsors = pending;
          _chartData = spots;
          _chartMonths = months;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Could not load dashboard data. Pull to refresh.';
        });
      }
    }
  }

  void _scheduleLoad(UserModel user) {
    if (_loadStarted) return;
    _loadStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService.logScreenView('organizer_dashboard');
      AnalyticsService.setUserProperties('organizer', user.city);
      _loadDashboardData(user);
    });
  }

  void _showCreateSponsorRequestSheet() {
    final user = ref.read(currentUserProvider).value;
    showSponsorRequestSheet(
      context,
      ref,
      onSubmitted: () {
        if (user != null) _loadDashboardData(user);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(
              child: Text('Access Denied.', style: TextStyle(color: Colors.white)),
            );
          }

          _scheduleLoad(user);

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.backgroundDark,
                  Color(0xFF0A1525),
                  AppColors.backgroundDark,
                ],
              ),
            ),
            child: SafeArea(
              child: _isLoading
                  ? _buildShimmerLoading()
                  : RefreshIndicator(
                onRefresh: () {
                  _loadStarted = true;
                  return _loadDashboardData(user);
                },
                color: AppColors.primaryTealLight,
                backgroundColor: AppColors.backgroundCard,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_loadError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _loadError!,
                            style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Header Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Welcome, ${user.name} 👋",
                                style: GoogleFonts.outfit(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTeal.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.primaryTealLight.withOpacity(0.3)),
                                ),
                                child: Text(
                                  "PLANORA ORGANIZER",
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryTealLight,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Alert sponsor badge
                          Stack(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.monetization_on_outlined, color: Colors.white70, size: 28),
                                onPressed: _showCreateSponsorRequestSheet,
                              ),
                              if (_pendingSponsors.isNotEmpty)
                                Positioned(
                                  right: 4,
                                  top: 4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      "${_pendingSponsors.length}",
                                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Analytics Cards Grid 2x2
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.4,
                        children: [
                          _buildAnalyticsCard(
                            title: "Total Events",
                            value: "${_analytics['totalEvents'] ?? 0}",
                            icon: Icons.event_seat_rounded,
                            iconColor: Colors.tealAccent,
                          ),
                          _buildAnalyticsCard(
                            title: "Tickets Sold",
                            value: "${_analytics['totalTicketsSold'] ?? 0}",
                            icon: Icons.confirmation_number_outlined,
                            iconColor: Colors.amberAccent,
                          ),
                          _buildAnalyticsCard(
                            title: "Total Revenue",
                            value: "PKR ${NumberFormat.compact().format(_analytics['totalRevenue'] ?? 0.0)}",
                            icon: Icons.wallet_rounded,
                            iconColor: Colors.greenAccent,
                          ),
                          _buildAnalyticsCard(
                            title: "Active Vendors",
                            value: "${_analytics['totalVendors'] ?? 0}",
                            icon: Icons.handshake_outlined,
                            iconColor: Colors.purpleAccent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      _buildOrganizerAiBanner(context),
                      const SizedBox(height: 24),

                      // Quick Actions Section
                      _buildSectionHeader("Quick Actions"),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildQuickActionButton(
                              icon: Icons.add_circle_outline_rounded,
                              label: 'Create Event',
                              onTap: () {
                                context
                                    .findAncestorStateOfType<OrganizerHomeScreenState>()
                                    ?.selectTab(2);
                              },
                            ),
                            const SizedBox(width: 12),
                            _buildQuickActionButton(
                              icon: Icons.handshake_outlined,
                              label: 'Add Vendor',
                              onTap: () => context.push('/vendors'),
                            ),
                            const SizedBox(width: 12),
                            _buildQuickActionButton(
                              icon: Icons.auto_awesome,
                              label: 'AI Assistant',
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryTeal,
                                  Color(0xFF6B4E9B),
                                ],
                              ),
                              onTap: () => _openAiAssistantTab(context),
                            ),
                            const SizedBox(width: 12),
                            _buildQuickActionButton(
                              icon: Icons.monetization_on_outlined,
                              label: 'Sponsorship',
                              onTap: _showCreateSponsorRequestSheet,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Monthly Revenue Chart
                      _buildSectionHeader("Monthly Revenue"),
                      const SizedBox(height: 12),
                      _buildChartCard(),
                      const SizedBox(height: 24),

                      // Recent Events List (last 3)
                      _buildSectionHeader("Recent Events"),
                      const SizedBox(height: 12),
                      if (_recentEvents.isEmpty)
                        _buildEmptyRecentEvents()
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _recentEvents.length,
                          itemBuilder: (context, index) {
                            final event = _recentEvents[index];
                            return _buildRecentEventCard(event);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
        loading: () => _buildShimmerLoading(),
        error: (err, stack) => const Center(child: Text("Error loading organizer profile.")),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.tealAccent.shade400,
      ),
    );
  }

  Widget _buildAnalyticsCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(icon, color: iconColor, size: 18),
                ],
              ),
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAiAssistantTab(BuildContext context) {
    context
        .findAncestorStateOfType<OrganizerHomeScreenState>()
        ?.selectTab(organizerAiTabIndex);
  }

  Widget _buildOrganizerAiBanner(BuildContext context) {
    return GestureDetector(
      onTap: () => _openAiAssistantTab(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryTeal.withValues(alpha: 0.12),
                  AppColors.secondaryBrick.withValues(alpha: 0.08),
                  AppColors.glassWhite,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                width: 1.2,
                color: AppColors.primaryTeal.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryTeal.withValues(alpha: 0.2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryTealLight.withValues(alpha: 0.45),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.psychology_rounded,
                    color: AppColors.primaryTealLight,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PlanoraAI',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ask me about budgeting, marketing, sponsorships and more',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.white60,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.primaryTealLight,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Gradient? gradient,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 108,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: gradient,
          color: gradient == null ? AppColors.glassWhite : null,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gradient != null
                    ? Colors.white.withValues(alpha: 0.15)
                    : AppColors.primaryTeal.withValues(alpha: 0.12),
              ),
              child: Icon(
                icon,
                color: gradient != null ? Colors.white : AppColors.primaryTealLight,
                size: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard() {
    if (_chartData.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.glassWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: const Center(child: Text("No transaction history available yet.")),
      );
    }

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final index = val.toInt();
                  if (index >= 0 && index < _chartMonths.length) {
                    return Text(
                      _chartMonths[index],
                      style: GoogleFonts.inter(color: Colors.white60, fontSize: 10),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 45,
                getTitlesWidget: (val, meta) {
                  return Text(
                    NumberFormat.compact().format(val),
                    style: GoogleFonts.inter(color: Colors.white60, fontSize: 10),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (spot) => AppColors.backgroundCard.withOpacity(0.85),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  return LineTooltipItem(
                    "PKR ${NumberFormat.decimalPattern().format(spot.y)}",
                    GoogleFonts.inter(
                      color: AppColors.primaryTealLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: _chartData,
              isCurved: true,
              color: AppColors.primaryTealLight,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primaryTeal.withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentEventCard(EventModel event) {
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

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventManagementScreen(event: event),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          // Event Banner Image Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: event.imageUrl.isNotEmpty
                ? Image.network(event.imageUrl, width: 50, height: 50, fit: BoxFit.cover)
                : Container(
                    width: 50,
                    height: 50,
                    color: Colors.teal.shade900,
                    child: const Icon(Icons.event, color: Colors.white54),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${event.formattedDate} • ${event.venue}",
                  style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Text(
                  event.status.name.toUpperCase(),
                  style: GoogleFonts.inter(
                    color: statusColor,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "PKR ${NumberFormat.compact().format(event.ticketsSold * event.ticketPrice)}",
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildEmptyRecentEvents() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          const Icon(Icons.event_busy_rounded, color: Colors.white30, size: 36),
          const SizedBox(height: 8),
          Text(
            "No events created yet.",
            style: GoogleFonts.inter(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: AppColors.glassWhite,
      highlightColor: Colors.white.withOpacity(0.15),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 60, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.4,
              children: List.generate(4, (index) => Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
            ),
            const SizedBox(height: 24),
            Container(height: 80, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
            const SizedBox(height: 24),
            Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
          ],
        ),
      ),
    );
  }
}
