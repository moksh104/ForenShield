import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/achievement_models.dart';
import '../presentation/providers/profile_provider.dart';
import '../../leaderboard/data/models/xp_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badges/rank_badge.dart';
import '../../../features/authentication/providers/auth_state_provider.dart';

final achievementsProvider = Provider<AchievementsOverview>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  final profile = ref.watch(profileProvider).profile;
  final currentXp = profile?.xpPoints ?? user?.totalXp ?? 0;
  final currentLevel = XpConfig.levelForXp(currentXp);
  final rankLabel = profile?.rankTitle ?? XpConfig.levelTitle(currentLevel);
  final xpForNextLevel =
      profile?.nextLevelXp ?? XpConfig.xpForNextLevel(currentXp) ?? currentXp;
  final levelProgress = XpConfig.progressToNextLevel(currentXp);
  final completionPercentage = ((profile?.stats.overallProgress ?? 0) / 100.0)
      .clamp(0.0, 1.0);
  final streak = profile?.stats.currentStreakDays ?? user?.currentStreak ?? 0;

  final badges = (profile?.badges ?? const [])
      .map(
        (b) => AchievementBadgeModel(
          id: b.id,
          title: b.title,
          description: b.description,
          icon: Icons.workspace_premium,
          unlocked: b.isUnlocked,
          progress: b.isUnlocked ? 1.0 : 0.0,
          color: ForenSemanticColors.success.t500,
        ),
      )
      .toList();

  return AchievementsOverview(
    rankLabel: rankLabel,
    rankTier: _rankTierForLabel(rankLabel),
    totalXp: currentXp,
    currentLevel: currentLevel,
    currentXp: currentXp,
    xpForNextLevel: xpForNextLevel,
    levelProgress: levelProgress,
    currentStreak: streak,
    completionPercentage: completionPercentage,
    badges: badges,
    certificates: const [],
  );
});

RankTier _rankTierForLabel(String label) {
  switch (label) {
    case 'Trainee':
      return RankTier.bronze;
    case 'Analyst':
      return RankTier.silver;
    case 'Investigator':
      return RankTier.gold;
    case 'Specialist':
      return RankTier.platinum;
    case 'Senior Analyst':
    case 'Master Investigator':
    case 'Chief Forensic Officer':
      return RankTier.diamond;
    default:
      return RankTier.bronze;
  }
}
