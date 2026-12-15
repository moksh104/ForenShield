import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/logger/app_logger.dart';
import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../routes/route_constants.dart';
import '../../../authentication/providers/auth_state_provider.dart';
import '../widgets/background_grid.dart';
import '../widgets/loading_bar.dart';
import '../widgets/splash_logo.dart';

/// Overridable server warm-up ping for Render cold-start recovery.
final serverWarmUpProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    try {
      final base = ApiConfig.baseUrl;
      final dio = Dio(
        BaseOptions(
          baseUrl: base,
          connectTimeout: ApiConfig.warmUpTimeout,
          receiveTimeout: ApiConfig.warmUpTimeout,
          sendTimeout: ApiConfig.warmUpTimeout,
        ),
      );
      await dio.get<void>(ApiEndpoints.health);
    } catch (_) {
      // Non-blocking: downstream auth/login calls handle connectivity cleanly.
    }
  };
});

/// Clean enterprise splash screen matching official design specification.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _hasNavigated = false;
  bool _isWarmingUp = true;
  Future<void>? _warmUpFuture;

  @override
  void initState() {
    super.initState();
    _warmUpFuture = _runWarmUp();
  }

  Future<void> _runWarmUp() async {
    try {
      await ref.read(serverWarmUpProvider)();
    } catch (_) {
      // Never block splash navigation if warm-up fails or phone is offline.
    } finally {
      if (mounted) {
        setState(() => _isWarmingUp = false);
      }
    }
  }

  Future<void> _onLoadingComplete() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    try {
      await (_warmUpFuture ?? Future<void>.value());
      if (!mounted) return;

      final authState = ref.read(authStateProvider);
      final user = authState.isLoading
          ? await ref.read(authStateProvider.future)
          : authState.value;

      if (!mounted) return;

      if (user != null) {
        AppLogger.d(
          '[SplashScreen] Active session verified. Routing to Mission Control.',
        );
        context.go(RouteConstants.missionControl);
        return;
      }

      final hasSeenOnboardingAsync = ref.read(hasSeenOnboardingProvider);
      final hasSeenOnboarding = hasSeenOnboardingAsync.isLoading
          ? await ref.read(hasSeenOnboardingProvider.future)
          : (hasSeenOnboardingAsync.value ?? false);

      if (!mounted) return;

      if (hasSeenOnboarding) {
        AppLogger.d('[SplashScreen] No active session. Routing to Login.');
        context.go(RouteConstants.login);
      } else {
        AppLogger.d('[SplashScreen] First time user. Routing to Onboarding.');
        context.go(RouteConstants.onboarding);
      }
    } catch (e) {
      AppLogger.w('[SplashScreen] Auth initialization check error: $e');
      if (mounted) {
        context.go(RouteConstants.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = AppColors.primary;
    final backgroundColor = isDark
        ? AppColors.bgBase
        : AppColors.lightBackground;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Top & Center Section (3D Shield Emblem, Title, Tagline & World Map Matrix)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SplashLogo(),
            ),

            const Spacer(flex: 1),

            // City Skyline & Suspension Bridge Vector Outline Artwork
            CitySkylineWidget(
              color: primaryColor.withValues(alpha: isDark ? 0.08 : 0.12),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Bottom Section: Status text + Progress bar + % counter + Encryption Notice
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: LoadingBar(
                statusText: _isWarmingUp
                    ? 'Connecting to secure server...'
                    : 'Initializing secure environment...',
                onComplete: _onLoadingComplete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
