import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/foren_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/states/empty_state.dart';
import '../../../mission_control/presentation/providers/mission_control_provider.dart';
import '../../../mission_control/presentation/providers/recent_activity_provider.dart';

class RecentActivitySection extends ConsumerWidget {
  const RecentActivitySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>()!;
    final recentAsync = ref.watch(recentActivityProvider);
    final fallbackActivities =
        ref.watch(missionControlProvider).data?.recentActivities ?? const [];
    final items = recentAsync.maybeWhen(
      data: (list) => list
          .map(
            (a) => (
              title: AppFormatters.activityTitle(
                type: a.type,
                rawTitle: a.title,
                subtitle: a.subtitle,
                xp: a.xp,
              ),
              subtitle: AppFormatters.statusLabel(a.subtitle),
              timestamp: AppFormatters.relativeTime(a.timestamp),
            ),
          )
          .toList(),
      orElse: () => fallbackActivities
          .map(
            (a) => (
              title: AppFormatters.activityTitle(
                type: a.type,
                rawTitle: a.title,
                subtitle: a.subtitle,
              ),
              subtitle: AppFormatters.statusLabel(a.subtitle),
              timestamp: AppFormatters.relativeTime(a.timestamp),
            ),
          )
          .toList(),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.history,
              title: 'No recent activity',
              message:
                  'Your recent courses, simulations, and investigations will appear here.',
            )
          else
            Column(
              children: items.take(4).map((activity) {
                return Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: foren.surfaceRaised1,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: foren.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (activity.subtitle.isNotEmpty)
                              Text(
                                activity.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: foren.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      if (activity.timestamp.isNotEmpty)
                        Text(
                          activity.timestamp,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: foren.textSecondary,
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
