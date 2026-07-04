import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../config/app_colors.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';

class AdminAnalyticsTab extends ConsumerStatefulWidget {
  const AdminAnalyticsTab({super.key});

  @override
  ConsumerState<AdminAnalyticsTab> createState() => _AdminAnalyticsTabState();
}

class _AdminAnalyticsTabState extends ConsumerState<AdminAnalyticsTab> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = ref.read(firestoreServiceProvider).getAdminStats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Planora Platform Analytics",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.backgroundDark, Color(0xFF0C1322), AppColors.backgroundDark],
              ),
            ),
          ),
          SafeArea(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _statsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                }
                if (snapshot.hasError) {
                  return const Center(child: Text("Failed to compute analytics charts."));
                }

                final stats = snapshot.data ?? {};
                final totalRev = stats['totalRevenue'] as double? ?? 0.0;
                final eventsByCategory = stats['eventsByCategory'] as Map<String, int>? ?? {};

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Total Platform Value Card
                      _buildSummaryCard(totalRev),
                      const SizedBox(height: 20),

                      // Platform Revenue Growth Line Chart
                      Text("Platform Revenue Growth (Growth Index)", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _buildRevenueLineChart(totalRev),
                      const SizedBox(height: 24),

                      // Events Count Per City Bar Chart
                      Text("Events Count Per Category Distribution", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _buildCategoryDistributionBarChart(eventsByCategory),
                      const SizedBox(height: 24),

                      // Top Performers section
                      Text("Top Performing Event Abstractions", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _buildTopPerformingEventsList(),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(double rev) {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("PLATFORM ESTIMATED VOLUME", style: GoogleFonts.inter(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            "PKR ${NumberFormat.decimalPattern().format(rev)}",
            style: GoogleFonts.outfit(color: Colors.tealAccent, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text("Aggregating ticket and VIP sales totals", style: GoogleFonts.inter(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildRevenueLineChart(double totalRev) {
    // Generate synthesized growth path terminating at totalRev
    final step = totalRev / 5;
    return _buildGlassCard(
      child: SizedBox(
        height: 180,
        child: LineChart(
          LineChartData(
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: 1,
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  const FlSpot(1, 0),
                  FlSpot(2, step * 0.4),
                  FlSpot(3, step * 1.2),
                  FlSpot(4, step * 2.8),
                  FlSpot(5, step * 4.2),
                  FlSpot(6, totalRev),
                ],
                isCurved: true,
                color: AppColors.primaryTealLight,
                barWidth: 3.5,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.primaryTealLight.withOpacity(0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDistributionBarChart(Map<String, int> categories) {
    if (categories.isEmpty) {
      return _buildGlassCard(child: const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No events recorded to map category counts.", style: TextStyle(color: Colors.white38)))));
    }

    final keys = categories.keys.toList();
    final spots = List.generate(keys.length, (index) {
      final val = categories[keys[index]] ?? 0;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: val.toDouble(),
            color: AppColors.primaryTealLight,
            width: 14,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });

    return _buildGlassCard(
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: spots,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: List.generate(keys.length, (index) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryTealLight)),
                  const SizedBox(width: 4),
                  Text(
                    "${keys[index].toUpperCase()} (${categories[keys[index]]})",
                    style: const TextStyle(color: Colors.white60, fontSize: 8),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformingEventsList() {
    final eventsStream = ref.watch(firestoreServiceProvider).getAllEvents();
    return StreamBuilder<List<EventModel>>(
      stream: eventsStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return _buildGlassCard(child: const Center(child: Text("No events loaded.", style: TextStyle(color: Colors.white38))));
        }

        // Sort events by revenue generated descending
        final sorted = List<EventModel>.from(list);
        sorted.sort((a, b) {
          final revA = (a.ticketsSold * a.ticketPrice) + (a.vipSold * a.vipPrice);
          final revB = (b.ticketsSold * b.ticketPrice) + (b.vipSold * b.vipPrice);
          return revB.compareTo(revA);
        });

        final top = sorted.take(3).toList();

        return _buildGlassCard(
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: top.length,
            separatorBuilder: (context, index) => const Divider(color: Colors.white10),
            itemBuilder: (context, index) {
              final e = top[index];
              final totalRev = (e.ticketsSold * e.ticketPrice) + (e.vipSold * e.vipPrice);
              return Row(
                children: [
                  Text("#${index + 1}", style: GoogleFonts.outfit(color: AppColors.primaryTealLight, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text("Category: ${e.category.name.toUpperCase()} • City: ${e.city}", style: const TextStyle(color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ),
                  Text("PKR ${NumberFormat.decimalPattern().format(totalRev)}", style: const TextStyle(color: Colors.tealAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              );
            },
          ),
        );
      },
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
}
