import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  static Future<void> logLogin(String method) async {
    await _safeLog(() => _analytics.logLogin(loginMethod: method));
  }

  static Future<void> logSignUp(String role) async {
    await _safeLog(() => _analytics.logSignUp(signUpMethod: role));
  }

  static Future<void> logEventViewed(String eventId, String eventTitle) async {
    await _safeLog(
      () => _analytics.logEvent(
        name: 'event_viewed',
        parameters: {'event_id': eventId, 'event_title': eventTitle},
      ),
    );
  }

  static Future<void> logTicketPurchased(
    String eventId,
    double amount,
    int quantity,
  ) async {
    await _safeLog(
      () => _analytics.logPurchase(
        currency: 'PKR',
        value: amount,
        items: [
          AnalyticsEventItem(itemId: eventId, quantity: quantity),
        ],
      ),
    );
  }

  static Future<void> logVendorViewed(String vendorId) async {
    await _safeLog(
      () => _analytics.logEvent(
        name: 'vendor_viewed',
        parameters: {'vendor_id': vendorId},
      ),
    );
  }

  static Future<void> logBookingMade(String vendorId) async {
    await _safeLog(
      () => _analytics.logEvent(
        name: 'booking_made',
        parameters: {'vendor_id': vendorId},
      ),
    );
  }

  static Future<void> logAIChat() async {
    await _safeLog(() => _analytics.logEvent(name: 'ai_chat_started'));
  }

  static Future<void> logOrganizerAIChat() async {
    await _safeLog(() => _analytics.logEvent(name: 'organizer_ai_chat_started'));
  }

  static Future<void> logScreenView(String screenName) async {
    await _safeLog(() => _analytics.logScreenView(screenName: screenName));
  }

  static Future<void> logEventCreated(String eventId, String title) async {
    await _safeLog(
      () => _analytics.logEvent(
        name: 'event_created',
        parameters: {'event_id': eventId, 'event_title': title},
      ),
    );
  }

  static Future<void> setUserProperties(String role, String city) async {
    await _safeLog(() async {
      await _analytics.setUserProperty(name: 'user_role', value: role);
      await _analytics.setUserProperty(name: 'user_city', value: city);
    });
  }

  static Future<void> _safeLog(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Analytics should never block the user journey.
    }
  }
}
