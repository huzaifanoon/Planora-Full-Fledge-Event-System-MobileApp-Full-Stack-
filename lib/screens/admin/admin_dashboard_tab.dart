import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../providers/auth_provider.dart';

class AdminDashboardTab extends ConsumerStatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  ConsumerState<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends ConsumerState<AdminDashboardTab> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  void _refreshStats() {
    setState(() {
      _statsFuture = ref.read(firestoreServiceProvider).getAdminStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () async {
          _refreshStats();
        },
        color: AppColors.primaryTealLight,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryTealLight),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Failed to load dashboard metrics.",
                  style: GoogleFonts.inter(color: AppColors.error),
                ),
              );
            }

            final stats = snapshot.data ?? {};
            final totalUsers = stats['totalUsers'] as int? ?? 0;
            final totalEvents = stats['totalEvents'] as int? ?? 0;
            final totalVendors = stats['totalVendors'] as int? ?? 0;
            final totalTicketsSold = stats['totalTicketsSold'] as int? ?? 0;
            final totalRevenue = stats['totalRevenue'] as double? ?? 0.0;
            final eventsByCategory = stats['eventsByCategory'] as Map<String, int>? ?? {};

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Dashboard Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Overview Metrics",
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Platform status & aggregations",
                            style: GoogleFonts.inter(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.analytics_outlined, color: AppColors.primaryTealLight),
                        onPressed: () => context.push('/admin/analytics'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Top Stats row 2x2 grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _buildMetricCard("Total Users", "$totalUsers", Icons.people_rounded),
                      _buildMetricCard("Total Events", "$totalEvents", Icons.event_seat_rounded),
                      _buildMetricCard("Total Vendors", "$totalVendors", Icons.storefront_rounded),
                      _buildMetricCard("Tickets Booked", "$totalTicketsSold", Icons.confirmation_number_rounded),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Platform Revenue Card
                  _buildPlatformRevenueCard(totalRevenue),
                  const SizedBox(height: 20),

                  // Events by Category Pie Chart
                  Text(
                    "Events by Category",
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildPieChartCard(eventsByCategory),
                  const SizedBox(height: 20),

                  // Recent Activity Feed
                  Text(
                    "Recent Activity Log",
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRecentActivityCard(firestore.getAdminActivityLogs(limit: 10)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon) {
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(color: Colors.white54, fontSize: 10),
                  ),
                  Icon(icon, color: AppColors.primaryTealLight, size: 16),
                ],
              ),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformRevenueCard(double amount) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Total Platform Revenue",
                    style: GoogleFonts.inter(color: Colors.white54, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "PKR ${NumberFormat.decimalPattern().format(amount)}",
                    style: GoogleFonts.outfit(
                      color: Colors.tealAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.tealAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPieChartCard(Map<String, int> data) {
    if (data.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.glassWhite, borderRadius: BorderRadius.circular(20)),
        child: Text("No events recorded yet.", style: GoogleFonts.inter(color: Colors.white38)),
      );
    }

    final categories = data.keys.toList();
    final total = data.values.fold<int>(0, (sum, val) => sum + val);

    final colors = [
      AppColors.primaryTeal,
      Colors.blue.shade400,
      AppColors.secondaryBrick,
      Colors.amber,
      Colors.purple.shade300,
      Colors.grey,
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.glassWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 160,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 40,
                    sections: List.generate(categories.length, (index) {
                      final category = categories[index];
                      final value = data[category] ?? 0;
                      final percentage = total > 0 ? (value / total * 100).toStringAsFixed(0) : '0';
                      return PieChartSectionData(
                        value: value.toDouble(),
                        title: '$percentage%',
                        radius: 50,
                        titleStyle: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                        color: colors[index % colors.length],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Legend
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: List.generate(categories.length, (index) {
                  final cat = categories[index];
                  final val = data[cat] ?? 0;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: colors[index % colors.length])),
                      const SizedBox(width: 6),
                      Text(
                        "${cat.toUpperCase()} ($val)",
                        style: GoogleFonts.inter(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivityCard(Stream<List<Map<String, dynamic>>> activityStream) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: activityStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: AppColors.primaryTealLight)));
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return Container(
            height: 100,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.glassWhite, borderRadius: BorderRadius.circular(20)),
            child: Text("No actions performed yet.", style: GoogleFonts.inter(color: Colors.white38)),
          );
        }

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
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: list.length,
                separatorBuilder: (context, index) => const Divider(color: Colors.white12, height: 16),
                itemBuilder: (context, index) {
                  final log = list[index];
                  final action = log['action'] as String? ?? 'performed action';
                  final targetType = log['targetType'] as String? ?? 'target';
                  final targetName = log['targetName'] as String? ?? '';
                  final timestamp = log['timestamp'] != null
                      ? DateFormat('d MMM HH:mm').format((log['timestamp'] as dynamic).toDate())
                      : 'Recently';

                  IconData icon;
                  Color iconColor;
                  switch (targetType) {
                    case 'user':
                      icon = Icons.person_rounded;
                      iconColor = AppColors.primaryTealLight;
                      break;
                    case 'event':
                      icon = Icons.event_seat_rounded;
                      iconColor = Colors.orangeAccent;
                      break;
                    case 'vendor':
                      icon = Icons.storefront_rounded;
                      iconColor = AppColors.secondaryBrick;
                      break;
                    default:
                      icon = Icons.bolt_rounded;
                      iconColor = Colors.white54;
                  }

                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: iconColor.withOpacity(0.12),
                        child: Icon(icon, color: iconColor, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action.replaceAll('_', ' ').toUpperCase(),
                              style: GoogleFonts.outfit(color: iconColor, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              targetName,
                              style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        timestamp,
                        style: GoogleFonts.inter(color: Colors.white38, fontSize: 9),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
