import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'env_config.dart';

/// Centralized API configuration for platform-aware URLs, timeouts, and headers.
class ApiConfig {
  ApiConfig._();

  /// Returns whether to use offline mock repositories instead of remote REST API endpoints.
  static bool get useMockApi {
    const definedMock = String.fromEnvironment('USE_MOCK_API');
    if (definedMock.isNotEmpty) {
      return definedMock.toLowerCase() == 'true';
    }
    if (EnvConfig.isInitialized) {
      final envMock = dotenv.env['USE_MOCK_API']?.trim().toLowerCase();
      if (envMock != null) {
        return envMock == 'true' || envMock == '1';
      }
    }
    return false;
  }

  /// Strips trailing slashes so endpoint paths always append cleanly.
  static String normalizeUrl(String url) {
    return url.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  /// Resolves the base URL, failing loudly in production/release builds if unconfigured.
  @visibleForTesting
  static String resolveBaseUrl({
    String? definedUrl,
    String? dotenvUrl,
    bool? isReleaseBuild,
    bool? isProdEnv,
    bool? isWebPlatform,
    bool? isAndroidPlatform,
  }) {
    final buildDefined = (definedUrl ?? const String.fromEnvironment('API_BASE_URL')).trim();
    if (buildDefined.isNotEmpty) {
      return normalizeUrl(buildDefined);
    }

    final resolvedDotenv = (dotenvUrl ??
            (EnvConfig.isInitialized ? (dotenv.env['API_BASE_URL'] ?? '') : ''))
        .trim();

    final release = isReleaseBuild ?? kReleaseMode;
    final prod = isProdEnv ?? (EnvConfig.isInitialized && EnvConfig.isProduction);

    if (release || prod) {
      if (resolvedDotenv.isNotEmpty) {
        return normalizeUrl(resolvedDotenv);
      }
      throw StateError(
        'API_BASE_URL is not configured for production/release build. '
        'Pass --dart-define=API_BASE_URL=https://<your-app>.onrender.com or set it in .env.',
      );
    }

    if (resolvedDotenv.isNotEmpty) {
      return normalizeUrl(resolvedDotenv);
    }

    if (isWebPlatform ?? kIsWeb) {
      return 'http://localhost:8000';
    }

    if (isAndroidPlatform ?? Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }

    return 'http://127.0.0.1:8000';
  }

  /// Returns the resolved base URL. Throws [StateError] in production/release when missing.
  static String get baseUrl => resolveBaseUrl();

  /// Non-null when configuration is missing/invalid (for displaying a fatal config error UI).
  static String? get configurationError {
    try {
      final url = baseUrl;
      if (url.isEmpty) {
        return 'API_BASE_URL is empty.';
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Resolves the normal API timeout (defaults to 20s; overridable via API_TIMEOUT ms).
  static Duration get timeout {
    if (EnvConfig.isInitialized) {
      final envTimeoutStr = dotenv.env['API_TIMEOUT'];
      if (envTimeoutStr != null) {
        final parsed = int.tryParse(envTimeoutStr);
        if (parsed != null && parsed > 0) {
          return Duration(milliseconds: parsed);
        }
      }
    }
    return const Duration(seconds: 20);
  }

  /// Extended cold-start warm-up timeout used exclusively on SplashScreen `/health.php`.
  static const Duration warmUpTimeout = Duration(seconds: 60);

  /// Default headers to include in all API requests.
  static Map<String, String> get defaultHeaders => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
}
