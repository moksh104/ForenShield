import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:forenshield/core/exceptions/app_exceptions.dart';
import 'package:forenshield/core/theme/foren_theme.dart';
import 'package:forenshield/core/utils/result.dart';
import 'package:forenshield/features/authentication/data/repository/auth_repository.dart';
import 'package:forenshield/features/authentication/providers/auth_providers.dart';
import 'package:forenshield/features/authentication/screens/forgot_password_screen.dart';
import 'package:forenshield/features/authentication/screens/otp_screen.dart';
import 'package:forenshield/features/authentication/screens/reset_password_screen.dart';
import 'package:forenshield/models/auth_response_model.dart';
import 'package:forenshield/models/user_model.dart';
import 'package:forenshield/routes/route_constants.dart';

class _FakeResetAuthRepository implements AuthRepository {
  AppException? otpException;
  AppException? resetException;
  int forgotPasswordCalls = 0;
  int verifyOtpCalls = 0;
  int resetPasswordCalls = 0;
  String? lastEmail;
  String? lastOtp;
  String? lastResetToken;
  String? lastNewPassword;
  String? returnedVerifyToken;

  @override
  Future<Result<bool>> forgotPassword({required String email}) async {
    forgotPasswordCalls++;
    lastEmail = email;
    return const Success(true);
  }

  @override
  Future<Result<String>> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    verifyOtpCalls++;
    lastEmail = email;
    lastOtp = otpCode;
    if (otpException != null) {
      return Failure(otpException!);
    }
    returnedVerifyToken = 'one_time_reset_tok_999';
    return Success(returnedVerifyToken!);
  }

  @override
  Future<Result<bool>> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    resetPasswordCalls++;
    lastEmail = email;
    lastResetToken = resetToken;
    lastNewPassword = newPassword;
    if (resetException != null) {
      return Failure(resetException!);
    }
    return const Success(true);
  }

  @override
  Future<Result<AuthResponseModel>> login({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<Result<AuthResponseModel>> register({
    required String email,
    required String password,
    required String displayName,
  }) => throw UnimplementedError();

  @override
  Future<Result<void>> logout({String? refreshToken}) =>
      throw UnimplementedError();

  @override
  Future<Result<UserModel>> getCurrentUser() => throw UnimplementedError();
}

GoRouter _buildTestRouter({String initialLocation = RouteConstants.forgotPassword}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RouteConstants.login,
        builder: (_, _) => const Scaffold(body: Center(child: Text('LOGIN_SCREEN'))),
      ),
      GoRoute(
        path: RouteConstants.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteConstants.otp,
        redirect: (_, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic> &&
              (extra['email'] ?? '').toString().trim().isNotEmpty) {
            return null;
          }
          return RouteConstants.login;
        },
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>;
          return OtpScreen(email: (extra['email'] ?? '').toString().trim());
        },
      ),
      GoRoute(
        path: RouteConstants.resetPassword,
        redirect: (_, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic> &&
              (extra['email'] ?? '').toString().trim().isNotEmpty &&
              (extra['resetToken'] ?? '').toString().trim().isNotEmpty) {
            return null;
          }
          return RouteConstants.login;
        },
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ResetPasswordScreen(
            email: (extra['email'] ?? '').toString().trim(),
            resetToken: (extra['resetToken'] ?? '').toString().trim(),
          );
        },
      ),
    ],
  );
}

Widget _wrapApp(AuthRepository repo, GoRouter router) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(
      routerConfig: router,
      theme: ThemeData.dark().copyWith(extensions: const [ForenColors.dark]),
    ),
  );
}

void main() {
  const secureChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late List<MethodCall> secureStorageCalls;

  setUp(() {
    secureStorageCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
          secureStorageCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, null);
  });

  testWidgets(
    'Happy path: verify returns token, writes nothing to secure storage, completes reset -> login',
    (tester) async {
      final repo = _FakeResetAuthRepository();
      final router = _buildTestRouter();

      await tester.pumpWidget(_wrapApp(repo, router));
      await tester.pump(const Duration(milliseconds: 500));

      // Step 1: Enter email and submit
      await tester.enterText(find.byType(TextFormField).first, 'analyst@forenshield.app');
      await tester.tap(find.text('GENERATE RESET TOKEN'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.forgotPasswordCalls, 1);
      expect(repo.lastEmail, 'analyst@forenshield.app');
      expect(find.text('Verify your email'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'Resend code in (01:00|00:5[89])')),
        findsOneWidget,
      );

      // Step 2: Enter 6-digit OTP into 6 boxes
      final otpBoxes = find.byType(TextField);
      expect(otpBoxes, findsNWidgets(6));
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpBoxes.at(i), '${i + 1}');
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.verifyOtpCalls, 1);
      expect(repo.lastOtp, '123456');
      expect(repo.returnedVerifyToken, 'one_time_reset_tok_999');
      expect(find.text('SET NEW PASSWORD'), findsOneWidget);

      // Assert verifyOtp wrote nothing to secure storage
      expect(
        secureStorageCalls.where((c) => c.method == 'write'),
        isEmpty,
      );

      // Step 3: Enter new password + confirmation
      final passFields = find.byType(TextFormField);
      expect(passFields, findsNWidgets(2));
      await tester.enterText(passFields.at(0), 'StrongPass!2026');
      await tester.enterText(passFields.at(1), 'StrongPass!2026');
      await tester.ensureVisible(find.text('UPDATE PASSWORD'));
      await tester.tap(find.text('UPDATE PASSWORD'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.resetPasswordCalls, 1);
      expect(repo.lastResetToken, 'one_time_reset_tok_999');
      expect(repo.lastNewPassword, 'StrongPass!2026');
      expect(find.text('LOGIN_SCREEN'), findsOneWidget);
      expect(secureStorageCalls.where((c) => c.method == 'write'), isEmpty);
    },
  );

  testWidgets(
    'Wrong OTP code shows generic error message and clears OTP fields',
    (tester) async {
      final repo = _FakeResetAuthRepository()
        ..otpException = const UnauthorizedException('Invalid or expired verification code.');
      final router = _buildTestRouter();

      await tester.pumpWidget(_wrapApp(repo, router));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(find.byType(TextFormField).first, 'analyst@forenshield.app');
      await tester.tap(find.text('GENERATE RESET TOKEN'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final otpBoxes = find.byType(TextField);
      expect(otpBoxes, findsNWidgets(6));
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpBoxes.at(i), '9');
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.verifyOtpCalls, 1);
      expect(find.text('Invalid or expired verification code.'), findsOneWidget);
      expect(find.text('SET NEW PASSWORD'), findsNothing);
      // Verify OTP fields were cleared on failure
      for (int i = 0; i < 6; i++) {
        final tf = tester.widget<TextField>(find.byType(TextField).at(i));
        expect(tf.controller?.text, isEmpty);
      }
    },
  );

  testWidgets(
    '429 rate-limited OTP shows rate-limit message',
    (tester) async {
      final repo = _FakeResetAuthRepository()
        ..otpException = const RateLimitException('Too many attempts. Please try again later.', 60);
      final router = _buildTestRouter();

      await tester.pumpWidget(_wrapApp(repo, router));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(find.byType(TextFormField).first, 'analyst@forenshield.app');
      await tester.tap(find.text('GENERATE RESET TOKEN'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final otpBoxes = find.byType(TextField);
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpBoxes.at(i), '1');
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.verifyOtpCalls, 1);
      expect(find.text('Too many attempts. Try again later.'), findsOneWidget);
      expect(find.text('SET NEW PASSWORD'), findsNothing);
    },
  );

  testWidgets(
    'Reset 401 redirects user back to forgot-password screen with snackbar',
    (tester) async {
      final repo = _FakeResetAuthRepository()
        ..resetException = const UnauthorizedException('Reset session expired or invalid.');
      final router = _buildTestRouter();

      await tester.pumpWidget(_wrapApp(repo, router));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(find.byType(TextFormField).first, 'analyst@forenshield.app');
      await tester.tap(find.text('GENERATE RESET TOKEN'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final otpBoxes = find.byType(TextField);
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpBoxes.at(i), '${i + 1}');
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('SET NEW PASSWORD'), findsOneWidget);
      final passFields = find.byType(TextFormField);
      await tester.enterText(passFields.at(0), 'StrongPass!2026');
      await tester.enterText(passFields.at(1), 'StrongPass!2026');
      await tester.ensureVisible(find.text('UPDATE PASSWORD'));
      await tester.tap(find.text('UPDATE PASSWORD'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.resetPasswordCalls, 1);
      expect(find.text('RESET ACCESS CREDENTIALS'), findsOneWidget);
      expect(
        find.text('Reset session expired or invalid. Please request a new code.'),
        findsOneWidget,
      );
    },
  );
}
