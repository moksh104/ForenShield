import '../../domain/entities/profile_entity.dart';

class UserStatsModel extends UserStatsEntity {
  const UserStatsModel({
    required super.totalLearningHours,
    required super.casesSolved,
    required super.coursesCompleted,
    required super.currentStreakDays,
    required super.securityScore,
    super.coursesEnrolled = 0,
    super.lessonsCompleted = 0,
    super.evidenceFound = 0,
    super.badgesEarned = 0,
    super.learningMinutes = 0,
    super.investigationMinutes = 0,
    super.overallProgress = 0,
  });

  factory UserStatsModel.fromJson(Map<String, dynamic> json) {
    return UserStatsModel(
      totalLearningHours:
          (json['total_learning_hours'] as num?)?.toDouble() ?? 0.0,
      casesSolved: json['cases_solved'] as int? ?? 0,
      coursesCompleted: json['courses_completed'] as int? ?? 0,
      currentStreakDays: json['current_streak_days'] as int? ?? 0,
      securityScore: json['security_score'] as int? ?? 0,
      coursesEnrolled: json['courses_enrolled'] as int? ?? 0,
      lessonsCompleted: json['lessons_completed'] as int? ?? 0,
      evidenceFound: json['evidence_found'] as int? ?? 0,
      badgesEarned: json['badges_earned'] as int? ?? 0,
      learningMinutes: json['learning_minutes'] as int? ?? 0,
      investigationMinutes: json['investigation_minutes'] as int? ?? 0,
      overallProgress: json['overall_progress'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_learning_hours': totalLearningHours,
      'cases_solved': casesSolved,
      'courses_completed': coursesCompleted,
      'current_streak_days': currentStreakDays,
      'security_score': securityScore,
      'courses_enrolled': coursesEnrolled,
      'lessons_completed': lessonsCompleted,
      'evidence_found': evidenceFound,
      'badges_earned': badgesEarned,
      'learning_minutes': learningMinutes,
      'investigation_minutes': investigationMinutes,
      'overall_progress': overallProgress,
    };
  }
}

class AchievementBadgeModel extends AchievementBadgeEntity {
  const AchievementBadgeModel({
    required super.id,
    required super.title,
    required super.description,
    required super.iconName,
    required super.unlockedDate,
    required super.xpReward,
    required super.isUnlocked,
  });

  factory AchievementBadgeModel.fromJson(Map<String, dynamic> json) {
    return AchievementBadgeModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconName: json['icon_name'] as String? ?? 'shield',
      unlockedDate: json['unlocked_date'] as String? ?? '',
      xpReward: json['xp_reward'] as int? ?? 100,
      isUnlocked: json['is_unlocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon_name': iconName,
      'unlocked_date': unlockedDate,
      'xp_reward': xpReward,
      'is_unlocked': isUnlocked,
    };
  }
}

class XpHistoryItemModel extends XpHistoryItemEntity {
  const XpHistoryItemModel({
    required super.id,
    required super.title,
    required super.source,
    required super.xpAmount,
    required super.timestamp,
  });

  factory XpHistoryItemModel.fromJson(Map<String, dynamic> json) {
    return XpHistoryItemModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      source: json['source'] as String? ?? '',
      xpAmount: json['xp_amount'] as int? ?? 50,
      timestamp: json['timestamp'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'source': source,
      'xp_amount': xpAmount,
      'timestamp': timestamp,
    };
  }
}

class ProfileModel extends ProfileEntity {
  const ProfileModel({
    required super.id,
    required super.fullName,
    required super.email,
    required super.role,
    required super.avatarUrl,
    required super.xpPoints,
    required super.rankTitle,
    required super.memberSince,
    required super.accountStatus,
    required super.level,
    required super.nextLevelXp,
    super.xpToNextLevel = 0,
    super.nextRank,
    required UserStatsModel super.stats,
    required List<AchievementBadgeModel> super.badges,
    required List<XpHistoryItemModel> super.xpHistory,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final rawUserStats = json['user_stats'] as Map<String, dynamic>?;
    final rawStats = json['stats'] as Map<String, dynamic>?;
    final mergedStats = <String, dynamic>{
      ...?rawStats,
      if (rawUserStats != null) ...{
        'courses_enrolled': rawUserStats['coursesEnrolled'],
        'courses_completed': rawUserStats['coursesCompleted'],
        'lessons_completed': rawUserStats['lessonsCompleted'],
        'cases_solved': rawUserStats['casesSolved'],
        'evidence_found': rawUserStats['evidenceFound'],
        'badges_earned': rawUserStats['badgesEarned'],
        'learning_minutes': rawUserStats['learningMinutes'],
        'investigation_minutes': rawUserStats['investigationMinutes'],
        'overall_progress': rawUserStats['overallProgress'],
        'current_streak_days': rawUserStats['streak'],
        'security_score': rawUserStats['securityScore'],
        'total_learning_hours':
            ((rawUserStats['learningMinutes'] as num?)?.toDouble() ?? 0.0) /
                60.0,
      },
    };

    return ProfileModel(
      id: (json['id'] ?? '').toString(),
      fullName: json['full_name'] as String? ?? 'Analyst',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'Trainee',
      avatarUrl: json['avatar_url'] as String? ?? '',
      xpPoints: json['xp_points'] as int? ?? 0,
      rankTitle: json['rank_title'] as String? ?? 'Trainee',
      memberSince: json['member_since'] as String? ?? '',
      accountStatus: json['account_status'] as String? ?? 'Active',
      level: json['level'] as int? ?? 1,
      nextLevelXp: json['next_level_xp'] as int? ?? 500,
      xpToNextLevel: (json['xp_to_next_level'] as num?)?.toInt() ??
          (rawUserStats?['xpToNextLevel'] as num?)?.toInt() ??
          0,
      nextRank: json['next_rank'] as String? ??
          rawUserStats?['nextRank'] as String?,
      stats: mergedStats.isNotEmpty
          ? UserStatsModel.fromJson(mergedStats)
          : _defaultStats,
      badges:
          (json['badges'] as List<dynamic>?)
              ?.map(
                (e) =>
                    AchievementBadgeModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      xpHistory:
          (json['xp_history'] as List<dynamic>?)
              ?.map(
                (e) => XpHistoryItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role,
      'avatar_url': avatarUrl,
      'xp_points': xpPoints,
      'rank_title': rankTitle,
      'member_since': memberSince,
      'account_status': accountStatus,
      'level': level,
      'next_level_xp': nextLevelXp,
      'xp_to_next_level': xpToNextLevel,
      'next_rank': nextRank,
      'stats': (stats as UserStatsModel).toJson(),
      'badges': badges
          .map((b) => (b as AchievementBadgeModel).toJson())
          .toList(),
      'xp_history': xpHistory
          .map((x) => (x as XpHistoryItemModel).toJson())
          .toList(),
    };
  }

  static const UserStatsModel _defaultStats = UserStatsModel(
    totalLearningHours: 0.0,
    casesSolved: 0,
    coursesCompleted: 0,
    currentStreakDays: 0,
    securityScore: 0,
  );
}
