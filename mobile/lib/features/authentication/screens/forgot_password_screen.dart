import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/effects/glass_effect.dart';
import '../../../core/effects/particle_background.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/foren_theme.dart';
import '../../../core/utils/app_error_messages.dart';
import '../../../core/validators/form_validators.dart';
import '../../../routes/route_constants.dart';
import '../presentation/widgets/auth_button.dart';
import '../presentation/widgets/auth_logo.dart';
import '../presentation/widgets/auth_text_field.dart';
import '../providers/auth_providers.dart';

/// Cybersecurity Forgot Password & 2FA OTP verification screen.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmitEmail() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final repository = ref.read(authRepositoryProvider);

    final result = await repository.forgotPassword(email: email);

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (success) {
        if (success) {
          context.push(
            RouteConstants.otp,
            extra: {'email': email, 'isPasswordReset': true},
          );
        } else {
          setState(() {
            _errorMessage =
                'We couldn\'t send a recovery code right now. Please try again.';
          });
        }
      },
      failure: (exception) {
        setState(() {
          _errorMessage = AppErrorMessages.from(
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
                  child: _buildEmailStep(context, theme, foren, primaryColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailStep(
    BuildContext context,
    ThemeData theme,
    ForenColors foren,
    Color primaryColor,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('email_step'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AuthLogo(
            compact: true,
          ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),
          const SizedBox(height: AppSpacing.xl),
          Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RESET ACCESS CREDENTIALS',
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
                      'Enter verified agent email to generate a security reset code',
                      style: TextStyle(
                        color: foren.textDisabled,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 100.ms)
              .slideY(begin: 0.08, end: 0),
          const SizedBox(height: AppSpacing.lg),
          if (_errorMessage != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                _errorMessage!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          AuthTextField(
                controller: _emailController,
                label: 'Agent Email Address',
                hintText: 'agent@forenshield.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                validator: FormValidators.email,
                onFieldSubmitted: (_) => _handleSubmitEmail(),
                prefixIcon: const Icon(Icons.email_outlined),
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 150.ms)
              .slideY(begin: 0.08, end: 0),
          const SizedBox(height: AppSpacing.lg),
          AuthButton(
                label: 'GENERATE RESET TOKEN',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _handleSubmitEmail,
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 200.ms)
              .slideY(begin: 0.08, end: 0),
        ],
      ),
    );
  }
}
