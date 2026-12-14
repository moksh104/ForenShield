import 'package:flutter/material.dart';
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
  bool shouldFailOtp = false;
  int forgotPasswordCalls = 0;
  int verifyOtpCalls = 0;
  int resetPasswordCalls = 0;
  String? lastEmail;
  String? lastOtp;
  String? lastResetToken;
  String? lastNewPassword;

  static final UserModel _user = UserModel(
    id: '42',
    email: 'analyst@forenshield.app',
    displayName: 'Test Analyst',
    totalXp: 800,
    rank: 'Analyst',
    currentStreak: 2,
    createdAt: DateTime(2026, 1, 1),
  );

  @override
  Future<Result<bool>> forgotPassword({required String email}) async {
    forgotPasswordCalls++;
    lastEmail = email;
    return const Success(true);
  }

  @override
  Future<Result<AuthResponseModel>> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    verifyOtpCalls++;
    lastEmail = email;
    lastOtp = otpCode;
    if (shouldFailOtp) {
      return const Failure(
        UnauthorizedException('Invalid or expired verification code.'),
      );
    }
    return Success(
      AuthResponseModel(
        accessToken: 'fake_access',
        refreshToken: 'fake_refresh',
        resetToken: 'one_time_reset_tok_999',
        user: _user,
      ),
    );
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

GoRouter _buildTestRouter() {
  return GoRouter(
    initialLocation: RouteConstants.forgotPassword,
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
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return OtpScreen(
            email: extra['email'] as String?,
            isPasswordReset: extra['isPasswordReset'] == true,
          );
        },
      ),
      GoRoute(
        path: RouteConstants.resetPassword,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return ResetPasswordScreen(
            email: (extra['email'] ?? '').toString(),
            resetToken: (extra['resetToken'] ?? '').toString(),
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
  testWidgets(
    'Happy path: email -> 6-box OTP -> new password -> login',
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

      // Step 2: Enter 6-digit OTP into 6 boxes
      final otpBoxes = find.byType(TextField);
      expect(otpBoxes, findsNWidgets(6));
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpBoxes.at(i), '${i + 1}');
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(repo.verifyOtpCalls, 1);
      expect(repo.lastOtp, '123456');
      expect(find.text('SET NEW PASSWORD'), findsOneWidget);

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
    },
  );

  testWidgets(
    'Wrong OTP path shows error and stays on OTP screen',
    (tester) async {
      final repo = _FakeResetAuthRepository()..shouldFailOtp = true;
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
      expect(find.text("That code doesn't look right. Please check it and try again."), findsOneWidget);
      expect(find.text('SET NEW PASSWORD'), findsNothing);
    },
  );
}
