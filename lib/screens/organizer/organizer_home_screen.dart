import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_colors.dart';
import '../attendee/vendors_tab.dart';
import '../shared/profile_screen.dart';
import 'create_event_screen.dart';
import 'my_events_tab.dart';
import 'organizer_chat_screen.dart';
import 'organizer_dashboard_tab.dart';

/// Bottom nav index for the PlanoraAI assistant tab.
const int organizerAiTabIndex = 4;

class OrganizerHomeScreen extends ConsumerStatefulWidget {
  const OrganizerHomeScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<OrganizerHomeScreen> createState() => OrganizerHomeScreenState();
}

class OrganizerHomeScreenState extends ConsumerState<OrganizerHomeScreen> {
  late int _currentIndex;

  final List<Widget> _tabs = const [
    OrganizerDashboardTab(),
    MyEventsTab(),
    CreateEventScreen(),
    VendorsTab(),
    OrganizerChatScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _tabs.length - 1);
  }

  void selectTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Colors.white12,
              width: 0.8,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: selectTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.backgroundDark,
          selectedItemColor: AppColors.primaryTealLight,
          unselectedItemColor: Colors.white38,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.event_outlined),
              activeIcon: Icon(Icons.event_rounded),
              label: 'My Events',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline_rounded),
              activeIcon: Icon(Icons.add_circle_rounded),
              label: 'Create',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront_rounded),
              label: 'Vendors',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_outlined),
              activeIcon: Icon(Icons.auto_awesome),
              label: 'AI Assistant',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
