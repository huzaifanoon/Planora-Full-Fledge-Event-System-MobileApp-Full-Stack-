import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_colors.dart';
import '../../widgets/glass_card.dart';
import 'events_tab.dart';
import 'my_tickets_tab.dart';
import 'profile_tab.dart';
import '../shared/ai_chat_screen.dart';

class AttendeeHomeScreen extends ConsumerStatefulWidget {
  const AttendeeHomeScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<AttendeeHomeScreen> createState() => _AttendeeHomeScreenState();
}

class _AttendeeHomeScreenState extends ConsumerState<AttendeeHomeScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, 3);
  }

  final List<Widget> _tabs = const [
    EventsTab(),
    MyTicketsTab(),
    AIChatScreen(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.backgroundDark, Color(0xFF0D1424), AppColors.backgroundDark],
              ),
            ),
          ),
          
          IndexedStack(
            index: _currentIndex,
            children: _tabs,
          ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
        child: GlassCard(
          borderRadius: 24,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            height: 72,
            indicatorColor: AppColors.primaryTeal.withValues(alpha: 0.2),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.primaryTealLight : Colors.white54,
              );
            }),
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, color: Colors.white54),
                selectedIcon: Icon(Icons.home_rounded, color: AppColors.primaryTealLight),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.local_activity_outlined, color: Colors.white54),
                selectedIcon: Icon(Icons.local_activity_rounded, color: AppColors.primaryTealLight),
                label: 'Tickets',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined, color: Colors.white54),
                selectedIcon: Icon(Icons.auto_awesome, color: AppColors.primaryTealLight),
                label: 'AI Chat',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded, color: Colors.white54),
                selectedIcon: Icon(Icons.person_rounded, color: AppColors.primaryTealLight),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
