import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:planora/config/app_routes.dart';
import 'package:planora/main.dart';

void main() {
  testWidgets('Planora opens onboarding when not completed', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_complete': false});
    AppRoutes.isOnboardingComplete = false;
    AppRoutes.startupLocation = '/onboarding';

    await tester.pumpWidget(const ProviderScope(child: PlanoraApp()));
    await tester.pumpAndSettle();

    expect(find.text('Discover Events Near You'), findsOneWidget);
  });
}
