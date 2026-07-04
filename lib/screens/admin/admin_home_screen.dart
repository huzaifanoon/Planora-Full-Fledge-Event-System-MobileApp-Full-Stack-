import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'admin_dashboard_tab.dart';
import 'admin_users_tab.dart';
import 'admin_events_tab.dart';
import 'admin_vendors_tab.dart';
import 'admin_sponsors_tab.dart';

class AdminHomeScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const AdminHomeScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant AdminHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() {
        _currentIndex = widget.initialTab;
      });
    }
  }

  Widget _tabForIndex(int index) {
    switch (index) {
      case 0:
        return const AdminDashboardTab();
      case 1:
        return const AdminUsersTab();
      case 2:
        return const AdminEventsTab();
      case 3:
        return const AdminVendorsTab();
      case 4:
        return const AdminSponsorsTab();
      default:
        return const AdminDashboardTab();
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        title: Row(
          children: [
            const Icon(
              Icons.shield_outlined,
              color: AppColors.secondaryBrick,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              "Planora Admin",
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.secondaryBrick.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.secondaryBrick, width: 0.8),
              ),
              child: Text(
                "ADMIN",
                style: GoogleFonts.inter(
                  color: AppColors.secondaryBrick,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Sign Out Action
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: AppColors.backgroundCard,
                  title: const Text("Sign Out"),
                  content: const Text("Are you sure you want to log out from Planora Admin?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text("Sign Out"),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(authServiceProvider).signOut();
                if (context.mounted) {
                  context.go('/login');
                }
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Dark gradient background
          Container(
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
          ),
          SafeArea(
            child: SizedBox.expand(
              child: _tabForIndex(_currentIndex),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          canvasColor: AppColors.backgroundDark,
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          selectedItemColor: AppColors.primaryTealLight,
          unselectedItemColor: Colors.white38,
          selectedLabelStyle: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.inter(fontSize: 10),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_rounded),
              label: "Dashboard",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_alt_rounded),
              label: "Users",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: "Events",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_rounded),
              label: "Vendors",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.handshake_rounded),
              label: "Sponsors",
            ),
          ],
        ),
      ),
    );
  }
}
