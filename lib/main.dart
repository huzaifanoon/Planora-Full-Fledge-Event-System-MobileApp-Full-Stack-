import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_routes.dart';
import 'config/app_theme.dart';
import 'firebase_options.dart';

/// Global key so snackbars/banners can be dismissed after navigation.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      await _loadEnvironment();

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Crashlytics setup
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;

      // Enable Analytics data collection explicitly
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

      final prefs = await SharedPreferences.getInstance();
      AppRoutes.isOnboardingComplete =
          prefs.getBool('onboarding_complete') ?? false;
      AppRoutes.startupLocation = await AppRoutes.resolveStartupLocation();

      _configureCrashlytics();

      runApp(const ProviderScope(child: PlanoraApp()));
    },
    (error, stackTrace) {
      unawaited(_recordFatalError(error, stackTrace));
    },
  );
}

Future<void> _loadEnvironment() async {
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    await dotenv.load(fileName: '.env', isOptional: true);
  }
}

void _configureCrashlytics() {
  if (_isCrashlyticsSupported && Firebase.apps.isNotEmpty) {
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      unawaited(_recordFatalError(error, stackTrace));
      return true;
    };
  }

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFF0A0F1E),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent,
                size: 60,
              ),
              const SizedBox(height: 16),
              const Text(
                'Oops! Something went wrong',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                kDebugMode
                    ? details.exceptionAsString()
                    : 'An unexpected error occurred. Our team has been notified.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  };
}

Future<void> _recordFatalError(Object error, StackTrace stackTrace) async {
  if (!_isCrashlyticsSupported || Firebase.apps.isEmpty) {
    return;
  }

  await FirebaseCrashlytics.instance.recordError(
    error,
    stackTrace,
    fatal: true,
  );
}

bool get _isCrashlyticsSupported {
  if (kIsWeb) {
    return false;
  }

  return switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => true,
    _ => false,
  };
}

class PlanoraApp extends ConsumerWidget {
  const PlanoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Planora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      routerConfig: AppRoutes.router,
    );
  }
}
