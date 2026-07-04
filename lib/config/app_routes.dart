import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/analytics_service.dart';
import 'app_colors.dart';

import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../models/event_model.dart';
import '../models/vendor_model.dart';
import '../screens/attendee/organizers_screen.dart';
import '../screens/attendee/ticket_purchase_screen.dart';
import '../screens/attendee/vendor_detail_screen.dart';
import '../screens/attendee/attendee_home_screen.dart';
import '../screens/attendee/event_detail_screen.dart';
import '../screens/attendee/my_tickets_tab.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/shared/ai_chat_screen.dart';
import '../screens/shared/profile_screen.dart';
import '../screens/attendee/profile_tab.dart';
import '../screens/shared/placeholder_screen.dart';
import '../screens/organizer/organizer_home_screen.dart';
import '../screens/organizer/event_management_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_user_detail_screen.dart';
import '../screens/admin/admin_event_detail_screen.dart';
import '../screens/admin/admin_analytics_tab.dart';
import '../screens/shared/notification_screen.dart';
import '../screens/attendee/vendors_tab.dart' as vendors_tab;
import '../screens/vendor/vendor_home_screen.dart';
import '../screens/vendor/create_listing_screen.dart';

/// Notifies [GoRouter] when Firebase auth state changes so redirects run after sign-out.
class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable() {
    FirebaseAuth.instance.authStateChanges().listen((_) => notifyListeners());
  }
}

class AppRoutes {
  const AppRoutes._();

  static bool isOnboardingComplete = false;
  static String startupLocation = '/login';
  static final _authRefresh = _AuthRefreshListenable();

  /// Resolves where the app should open (no splash screen).
  static Future<String> resolveStartupLocation() async {
    if (!isOnboardingComplete) return '/onboarding';

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return '/login';

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        return switch (doc.data()!['role'] as String?) {
          'admin' => '/admin/dashboard',
          'organizer' => '/organizer/home',
          'vendor' => '/vendor/dashboard',
          _ => '/attendee/home',
        };
      }
    } catch (_) {}

    return '/attendee/home';
  }

  static final GoRouter router = GoRouter(
    initialLocation: startupLocation,
    refreshListenable: _authRefresh,
    redirect: _authGuard,
    observers: [AnalyticsService.observer],
    routes: [
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/attendee/home',
        name: 'attendee-home',
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
          return AttendeeHomeScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/attendee/event/:id',
        name: 'attendee-event',
        builder: (context, state) {
          final extra = state.extra;
          return EventDetailScreen(
            eventId: state.pathParameters['id'] ?? '',
            initialEvent: extra is EventModel ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/attendee/purchase',
        name: 'attendee-ticket-purchase',
        builder: (context, state) {
          final event = state.extra;
          if (event is EventModel) {
            return TicketPurchaseScreen(event: event);
          }
          return const PlaceholderScreen(title: 'Event details required');
        },
      ),
      GoRoute(
        path: '/attendee/vendors',
        name: 'attendee-vendors',
        builder: (context, state) => const vendors_tab.VendorsTab(),
      ),
      GoRoute(
        path: '/attendee/vendor/:id',
        name: 'attendee-vendor',
        builder: (context, state) {
          final vendor = state.extra;
          if (vendor is VendorModel) {
            return VendorDetailScreen(vendor: vendor);
          }
          return const PlaceholderScreen(title: 'Vendor details required');
        },
      ),
      GoRoute(
        path: '/attendee/organizers',
        name: 'attendee-organizers',
        builder: (context, state) => const OrganizersScreen(),
      ),
      GoRoute(
        path: '/attendee/tickets',
        name: 'attendee-tickets',
        builder: (context, state) => Scaffold(
          backgroundColor: AppColors.backgroundDark,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.go('/attendee/home'),
            ),
            title: const Text('My Tickets'),
          ),
          body: const MyTicketsTab(),
        ),
      ),
      GoRoute(
        path: '/attendee/ai-chat',
        name: 'attendee-ai-chat',
        builder: (context, state) => const AIChatScreen(),
      ),
      GoRoute(
        path: '/attendee/profile',
        name: 'attendee-profile',
        builder: (context, state) => const ProfileTab(),
      ),
      GoRoute(
        path: '/organizer/home',
        name: 'organizer-home',
        builder: (context, state) => const OrganizerHomeScreen(),
      ),
      GoRoute(
        path: '/organizer/dashboard',
        name: 'organizer-dashboard',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Organizer Dashboard'),
      ),
      GoRoute(
        path: '/organizer/create-event',
        name: 'organizer-create-event',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Create Event'),
      ),
      GoRoute(
        path: '/organizer/events',
        name: 'organizer-events',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Organizer Events'),
      ),
      GoRoute(
        path: '/organizer/event/:id',
        name: 'organizer-event',
        builder: (context, state) {
          final event = state.extra;
          if (event is EventModel) {
            return EventManagementScreen(event: event);
          }
          return const PlaceholderScreen(title: 'Event details required');
        },
      ),
      GoRoute(
        path: '/organizer/vendors',
        name: 'organizer-vendors',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Organizer Vendors'),
      ),
      GoRoute(
        path: '/organizer/sponsors',
        name: 'organizer-sponsors',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Sponsor Requests'),
      ),
      GoRoute(
        path: '/organizer/ai-chat',
        name: 'organizer-ai-chat',
        builder: (context, state) => const AIChatScreen(),
      ),
      GoRoute(
        path: '/organizer/profile',
        name: 'organizer-profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/vendor/dashboard',
        name: 'vendor-dashboard',
        builder: (context, state) => const VendorHomeScreen(),
      ),
      GoRoute(
        path: '/vendor/listings',
        name: 'vendor-listings',
        builder: (context, state) => const VendorHomeScreen(),
      ),
      GoRoute(
        path: '/vendor/create-listing',
        name: 'vendor-create-listing',
        builder: (context, state) => CreateListingScreen(
          vendor: state.extra as VendorModel?,
        ),
      ),
      GoRoute(
        path: '/vendor/bookings',
        name: 'vendor-bookings',
        builder: (context, state) => const VendorHomeScreen(),
      ),
      GoRoute(
        path: '/vendor/profile',
        name: 'vendor-profile',
        builder: (context, state) => const VendorHomeScreen(),
      ),
      GoRoute(
        path: '/admin/dashboard',
        name: 'admin-dashboard',
        builder: (context, state) => const AdminHomeScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/admin/users',
        name: 'admin-users',
        builder: (context, state) => const AdminHomeScreen(initialTab: 1),
      ),
      GoRoute(
        path: '/admin/events',
        name: 'admin-events',
        builder: (context, state) => const AdminHomeScreen(initialTab: 2),
      ),
      GoRoute(
        path: '/admin/vendors',
        name: 'admin-vendors',
        builder: (context, state) => const AdminHomeScreen(initialTab: 3),
      ),
      GoRoute(
        path: '/admin/sponsors',
        name: 'admin-sponsors',
        builder: (context, state) => const AdminHomeScreen(initialTab: 4),
      ),
      GoRoute(
        path: '/admin/analytics',
        name: 'admin-analytics',
        builder: (context, state) => const AdminAnalyticsTab(),
      ),
      GoRoute(
        path: '/admin/user/:id',
        name: 'admin-user-detail',
        builder: (context, state) {
          final userId = state.pathParameters['id'] ?? '';
          return AdminUserDetailScreen(userId: userId);
        },
      ),
      GoRoute(
        path: '/admin/event-detail/:id',
        name: 'admin-event-detail',
        builder: (context, state) {
          final event = state.extra;
          if (event is EventModel) {
            return AdminEventDetailScreen(event: event);
          }
          return const PlaceholderScreen(title: 'Event details required');
        },
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationScreen(),
      ),
      GoRoute(
        path: '/vendors',
        name: 'vendors',
        builder: (context, state) => const vendors_tab.VendorsTab(),
      ),
    ],
    errorBuilder: (context, state) =>
        const PlaceholderScreen(title: 'Page Not Found'),
  );

  static String? _authGuard(BuildContext context, GoRouterState state) {
    final location = state.uri.path;

    // Onboarding check middleware
    if (!isOnboardingComplete &&
        location != '/onboarding' &&
        location != '/login' &&
        location != '/register' &&
        location != '/forgot-password') {
      return '/onboarding';
    }

    final protectedRoute =
        location.startsWith('/attendee') ||
        location.startsWith('/organizer') ||
        location.startsWith('/vendor') ||
        location.startsWith('/admin');

    if (!protectedRoute) return null;
    if (Firebase.apps.isEmpty) return '/login';

    final authenticated = FirebaseAuth.instance.currentUser != null;
    return authenticated ? null : '/login';
  }
}
