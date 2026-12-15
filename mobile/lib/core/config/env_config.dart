import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration class for managing environment variables securely.
class EnvConfig {
  EnvConfig._();

  static bool _isInitialized = false;

  /// Returns whether the environment configuration has been initialized.
  static bool get isInitialized => _isInitialized;

  /// Initializes the environment configuration by loading the `.env` file.
  static Future<void> init() async {
    if (_isInitialized) return;

    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // Allow builds running strictly via --dart-define when .env is absent.
    }

    _isInitialized = true;
  }

  static void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'EnvConfig has not been initialized. Call EnvConfig.init() first.',
      );
    }
  }

  /// Resolves APP_ENV from --dart-define first, falling back to .env.
  static String get appEnv {
    const definedEnv = String.fromEnvironment('APP_ENV');
    if (definedEnv.isNotEmpty) {
      return definedEnv.trim().toLowerCase();
    }
    if (_isInitialized) {
      final env = dotenv.env['APP_ENV']?.trim().toLowerCase();
      if (env != null && env.isNotEmpty) {
        return env;
      }
    }
    return '';
  }

  /// Returns true if the application is running in debug mode.
  static bool get isDebug => kDebugMode;

  /// Returns true if the application is running in a development environment.
  static bool get isDevelopment {
    _ensureInitialized();
    final env = appEnv;
    return env == 'dev' || env == 'development' || isDebug;
  }

  /// Returns true if the application is running in a production environment.
  static bool get isProduction {
    _ensureInitialized();
    final env = appEnv;
    return env == 'prod' || env == 'production' || kReleaseMode;
  }
}
