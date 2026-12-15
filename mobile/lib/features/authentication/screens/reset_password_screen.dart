import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/effects/glass_effect.dart';
import '../../../core/effects/particle_background.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/extensions/build_context_extension.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/foren_theme.dart';
import '../../../core/utils/app_error_messages.dart';
import '../../../routes/route_constants.dart';
import '../presentation/widgets/auth_button.dart';
import '../presentation/widgets/auth_logo.dart';
import '../presentation/widgets/auth_text_field.dart';
import '../providers/auth_providers.dart';

/// New password screen reached after verified 6-digit OTP in forgot-password flow.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String email;
  final String resetToken;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.resetToken,
  });

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a new password.';
    if (v.length < 8) return 'Password must be at least 8 characters.';
    if (utf8.encode(v).length > 72) {
      return 'Password must be at most 72 bytes.';
    }
    return null;
  }

  String? _validateConfirm(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Confirm your new password.';
    if (v != _passwordController.text) return 'Passwords do not match.';
    return null;
  }

  Future<void> _submitNewPassword() async {
    final email = widget.email.trim();
    final resetToken = widget.resetToken.trim();
    if (email.isEmpty || resetToken.isEmpty) {
      context.showErrorSnackBar(
        'Reset session expired or invalid. Please request a new code.',
      );
      context.go(RouteConstants.forgotPassword);
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ref.read(authRepositoryProvider).resetPassword(
          email: email,
          resetToken: resetToken,
          newPassword: _passwordController.text,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (updated) {
        if (updated) {
          context.showSuccessSnackBar(
            'Password updated. Sign in with your new credentials.',
          );
          context.go(RouteConstants.login);
        } else {
          setState(() {
            _errorMessage = 'Could not update password. Please try again.';
          });
        }
      },
      failure: (exception) {
        if (exception is UnauthorizedException) {
          context.showErrorSnackBar(
            'Reset session expired or invalid. Please request a new code.',
          );
          context.go(RouteConstants.forgotPassword);
          return;
        }
        setState(() {
          _errorMessage = exception is RateLimitException
              ? 'Too many attempts. Try again later.'
              : AppErrorMessages.from(
                  exception,
                  context: AppErrorContext.forgotPassword,
                );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>()!;
    final primaryColor = theme.colorScheme.primary;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          color: foren.textSecondary,
          onPressed: () => context.pop(),
        ),
      ),
      body: ParticleBackground(
        numberOfParticles: 20,
        particleColor: primaryColor,
        duration: const Duration(seconds: 16),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg + bottomInset,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GlassEffect(
                  blurX: 18.0,
                  blurY: 18.0,
                  opacity: 0.14,
                  borderRadius: AppRadius.borderRadiusLg,
                  border: Border.all(
                    color: foren.borderSubtle.withValues(alpha: 0.4),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AuthLogo(compact: true))
                            .animate()
                            .fadeIn(duration: 400.ms),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'SET NEW PASSWORD',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Create a strong password for ${widget.email}',
                          style: TextStyle(
                            color: foren.textDisabled,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (_errorMessage != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: foren.critical.t500.withValues(alpha: 0.14),
                              borderRadius: AppRadius.borderRadiusMd,
                              border: Border.all(
                                color: foren.critical.t500.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: foren.critical.t500,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        AuthTextField(
                          controller: _passwordController,
                          label: 'New Password',
                          hintText: 'Minimum 8 characters',
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          validator: _validatePassword,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AuthTextField(
                          controller: _confirmController,
                          label: 'Confirm Password',
                          hintText: 'Re-enter new password',
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          validator: _validateConfirm,
                          onFieldSubmitted: (_) => _submitNewPassword(),
                          prefixIcon: const Icon(Icons.lock_reset_outlined),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AuthButton(
                          label: 'UPDATE PASSWORD',
                          isLoading: _isLoading,
                          onPressed: _isLoading ? null : _submitNewPassword,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
