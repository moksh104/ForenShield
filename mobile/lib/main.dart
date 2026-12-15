import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/api_config.dart';
import 'core/config/env_config.dart';
import 'core/services/firebase_service.dart';
import 'core/services/local_notification_service.dart';
import 'core/storage/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_provider.dart';
import 'routes/app_router.dart';

/// ===========================================================================
/// ForenShield
/// Learn • Investigate • Defend
/// ===========================================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await EnvConfig.init();

  // Initialize local storage before the app starts.
  await StorageService.init();

  // Initialize Firebase & Messaging with in-app/local notifications fallback
  if (!kIsWeb) {
    try {
      debugPrint('MAIN: Initializing Firebase...');
      await Firebase.initializeApp();
      ForenFirebaseService.isAvailable = true;
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await ForenFirebaseService.initialize();
    } catch (e) {
      ForenFirebaseService.isAvailable = false;
      debugPrint('MAIN: Firebase unavailable ($e); using in-app notifications fallback.');
      await LocalNotificationService.initialize();
    }
  } else {
    ForenFirebaseService.isAvailable = false;
  }

  runApp(const ProviderScope(child: ForenShieldApp()));
}

class ForenShieldApp extends ConsumerWidget {
  const ForenShieldApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configError = ApiConfig.configurationError;
    if (configError != null) {
      return MaterialApp(
        title: 'ForenShield',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 52),
                    const SizedBox(height: 16),
                    const Text(
                      'API URL not configured',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      configError,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'ForenShield',
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),

      // Navigation
      routerConfig: router,
    );
  }
}
