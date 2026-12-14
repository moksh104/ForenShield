import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/extensions/build_context_extension.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/foren_theme.dart';
import '../../../../core/utils/app_error_messages.dart';
import '../../../../routes/route_constants.dart';
import '../../../authentication/providers/auth_state_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/device_management_provider.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_switch.dart';
import '../widgets/settings_tile.dart';
import 'about_page.dart';
import 'device_management_page.dart';
import 'login_history_page.dart';
import 'storage_management_page.dart';
import 'privacy_controls_page.dart';
import 'notification_preferences_page.dart';

/// Complete Settings Module Screen for ForenShield.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoggingOut = false;

  /// Shows a success notification. Prefer context.showSuccessSnackBar for
  /// error/info variants — this helper is kept for legacy callers that expect
  /// a success-coloured snack without importing the extension explicitly.
  void _notify(String message) {
    if (!mounted) return;
    context.showSuccessSnackBar(message);
  }

  // ── Account Dialogs ────────────────────────────────────────────────────────

  Future<void> _handleLogout() async {
    final confirmed = await SettingsDialog.showConfirmation(
      context: context,
      title: 'Sign Out',
      message:
          'You\'ll need to sign in again to access your account. Are you sure?',
      confirmText: 'Sign Out',
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    await ref.read(authStateProvider.notifier).logout();
    if (!mounted) return;

    context.showSuccessSnackBar('You\'re signed out.');
    context.go(RouteConstants.login);
  }

  void _showDeleteAccountDialog() {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>() ?? ForenColors.dark;
    final passwordCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        title: Text(
          'Delete Account',
          style: TextStyle(
            color: foren.critical.t500,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This action is irreversible. All your data, achievements, and courses will be permanently deleted.',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: passwordCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Enter Password to Confirm',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                filled: true,
                fillColor: foren.surfaceRaised1,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: foren.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: foren.critical.t500,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (passwordCtrl.text.isEmpty) {
                context.showErrorSnackBar('Password is required.');
                return;
              }

              final password = passwordCtrl.text;
              Navigator.pop(ctx);

              try {
                setState(() => _isLoggingOut = true);
                await ref
                    .read(settingsApiServiceProvider)
                    .deleteAccount(password);
                if (!mounted) return;

                await ref.read(authStateProvider.notifier).logout();
                if (!mounted) return;
                context.goNamed(RouteConstants.login);
              } catch (e) {
                if (!mounted) return;
                setState(() => _isLoggingOut = false);
                context.showErrorSnackBar(
                  AppErrorMessages.from(
                    e,
                    context: AppErrorContext.deleteAccount,
                  ),
                );
              }
            },
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }

  // ── Appearance Pickers ─────────────────────────────────────────────────────

  void _showThemeDialog() async {
    final settings = ref.read(settingsProvider);
    final selected = await SettingsDialog.showOptionPicker<ThemeMode>(
      context: context,
      title: 'Select Theme Mode',
      currentValue: settings.themeMode,
      options: [
        {'label': 'Dark Cyber Theme (Default)', 'value': ThemeMode.dark},
        {'label': 'Light Mode', 'value': ThemeMode.light},
        {'label': 'System Default', 'value': ThemeMode.system},
      ],
    );

    if (selected != null) {
      ref.read(settingsProvider.notifier).setThemeMode(selected);
      _notify('Theme mode updated');
    }
  }

  void _showFontScaleDialog() async {
    final settings = ref.read(settingsProvider);
    final selected = await SettingsDialog.showFontScalePicker(
      context: context,
      currentScale: settings.fontScale,
    );

    if (selected != null) {
      ref.read(settingsProvider.notifier).setFontScale(selected);
      _notify('Font scale set to ${(selected * 100).toInt()}%');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>() ?? ForenColors.dark;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: const Text('Settings'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── SECTION 1: ACCOUNT SETTINGS ─────────────────────────────────
          SettingsSection(
            title: 'Account Settings',
            headerIcon: Icons.person_rounded,
            children: [
              SettingsTile(
                icon: Icons.account_circle_outlined,
                title: 'Profile Information',
                subtitle: 'View and update your agent credentials',
                onTap: () => context.push(RouteConstants.profile),
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.logout_rounded,
                iconColor: foren.warning.t500,
                title: 'Logout',
                subtitle: 'Sign out of your active session safely',
                isDestructive: true,
                trailing: _isLoggingOut
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: _handleLogout,
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.person_remove_rounded,
                iconColor: foren.critical.t500,
                title: 'Delete Account',
                subtitle: 'Permanently delete your account and stored data',
                isDestructive: true,
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showDeleteAccountDialog(),
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 2: NOTIFICATION SETTINGS ─────────────────────────────
          SettingsSection(
            title: 'Notification Preferences',
            headerIcon: Icons.notifications_active_rounded,
            children: [
              SettingsSwitch(
                icon: Icons.notifications_outlined,
                title: 'Push Notifications',
                subtitle: 'Receive real-time push alerts',
                value: settings.pushNotifications,
                onChanged: notifier.togglePushNotifications,
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.tune_rounded,
                title: 'Notification Categories',
                subtitle: 'Manage specific module alerts',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => const NotificationPreferencesPage(),
                  ),
                ),
                showDivider: true,
              ),
              SettingsSwitch(
                icon: Icons.volume_up_outlined,
                title: 'Notification Sound',
                subtitle: 'Play audio alert on new notification',
                value: settings.soundEnabled,
                onChanged: notifier.toggleSoundEnabled,
                showDivider: true,
              ),
              SettingsSwitch(
                icon: Icons.vibration_rounded,
                title: 'Vibration Alerts',
                subtitle: 'Haptic feedback on threat alerts',
                value: settings.vibrationEnabled,
                onChanged: notifier.toggleVibrationEnabled,
                showDivider: true,
              ),
              SettingsSwitch(
                icon: Icons.email_outlined,
                title: 'Email Notifications',
                subtitle: 'Weekly summary and critical alerts',
                value: settings.emailAlerts,
                onChanged: notifier.toggleEmailAlerts,
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.category_outlined,
                title: 'Topic Subscriptions',
                subtitle: '${settings.topicSubscriptions.length} active topics',
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => Consumer(
                      builder: (context, ref, _) {
                        final s = ref.watch(settingsProvider);
                        final n = ref.read(settingsProvider.notifier);

                        return AlertDialog(
                          backgroundColor: theme.colorScheme.surface,
                          title: const Text('Topic Subscriptions'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children:
                                [
                                  'Threat Intelligence',
                                  'Academy Updates',
                                  'Security Bulletins',
                                  'System Maintenance',
                                ].map((topic) {
                                  final isSubbed = s.topicSubscriptions
                                      .contains(topic);
                                  return CheckboxListTile(
                                    title: Text(topic),
                                    value: isSubbed,
                                    onChanged: (_) =>
                                        n.toggleTopicSubscription(topic),
                                  );
                                }).toList(),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Done'),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 3: APPEARANCE SETTINGS ──────────────────────────────
          SettingsSection(
            title: 'Appearance',
            headerIcon: Icons.palette_outlined,
            children: [
              SettingsTile(
                icon: Icons.dark_mode_outlined,
                title: 'Theme Mode',
                subtitle: settings.themeMode == ThemeMode.dark
                    ? 'Dark Cyber Theme'
                    : (settings.themeMode == ThemeMode.light
                          ? 'Light Mode'
                          : 'System Default'),
                onTap: _showThemeDialog,
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.format_size_rounded,
                title: 'Font Scaling',
                subtitle: '${(settings.fontScale * 100).toInt()}% font scale',
                onTap: _showFontScaleDialog,
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 4: SECURITY SETTINGS ────────────────────────────────
          SettingsSection(
            title: 'Security',
            headerIcon: Icons.security_rounded,
            children: [
              SettingsTile(
                icon: Icons.devices_other_rounded,
                title: 'Device Management',
                subtitle: 'Manage active sessions across devices',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => const DeviceManagementPage(),
                  ),
                ),
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.history_rounded,
                title: 'Login Audit History',
                subtitle: 'View security login attempt logs',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (ctx) => const LoginHistoryPage()),
                ),
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 5: PRIVACY SETTINGS ─────────────────────────────────
          SettingsSection(
            title: 'Privacy & Data',
            headerIcon: Icons.privacy_tip_outlined,
            children: [
              SettingsTile(
                icon: Icons.security_outlined,
                title: 'Privacy Controls',
                subtitle: 'Manage data sharing and permissions',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => const PrivacyControlsPage(),
                  ),
                ),
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.cleaning_services_rounded,
                title: 'Clear Cache',
                subtitle: 'Remove temporary files & images',
                onTap: () async {
                  final cleared = await notifier.clearCache();
                  _notify('Cleared $cleared MB of cached temporary files.');
                },
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 6: APPLICATION SETTINGS ─────────────────────────────
          SettingsSection(
            title: 'Application',
            headerIcon: Icons.app_settings_alt_rounded,
            children: [
              SettingsTile(
                icon: Icons.storage_rounded,
                title: 'Storage Management',
                subtitle: 'Inspect app storage & downloaded courses',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => const StorageManagementPage(),
                  ),
                ),
                showDivider: true,
              ),
              SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'About ForenShield',
                subtitle: 'Version 2.4.0 (Build 2026.08)',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (ctx) => const AboutPage()),
                ),
                showDivider: false,
              ),
            ],
          ),

          // ── SECTION 7: ADVANCED ─────────────────────────────────────────
          SettingsSection(
            title: 'Advanced',
            headerIcon: Icons.tune_rounded,
            children: [
              SettingsTile(
                icon: Icons.restore_rounded,
                iconColor: foren.critical.t500,
                title: 'Reset Settings',
                subtitle: 'Restore all application preferences to defaults',
                isDestructive: true,
                onTap: () async {
                  final confirmed = await SettingsDialog.showConfirmation(
                    context: context,
                    title: 'Reset All Settings',
                    message:
                        'Are you sure you want to restore all application preferences to their default values? This will not delete your account data, courses, or achievements.',
                    confirmText: 'Reset',
                    isDestructive: true,
                  );
                  if (confirmed == true) {
                    await notifier.resetSettings();
                    if (context.mounted) {
                      _notify('All settings restored to defaults');
                    }
                  }
                },
                showDivider: false,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
