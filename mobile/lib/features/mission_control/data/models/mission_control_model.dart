import '../../domain/entities/mission_control_entity.dart';

/// Data model for Mission Control Dashboard serialization.
class MissionControlModel extends MissionControlEntity {
  const MissionControlModel({
    required super.userName,
    required super.userAvatarUrl,
    required super.rankTitle,
    required super.xpPoints,
    required super.userLevel,
    required super.nextLevelXp,
    required super.overallThreatLevel,
    required super.securityScore,
    required super.todayRiskMessage,
    required super.currentMissionTitle,
    required super.missionEstimatedMinutes,
    required super.missionDifficulty,
    required super.missionProgress,
    required super.isMissionCompleted,
    required super.currentCourseTitle,
    required super.currentModuleTitle,
    required super.courseCompletionPercentage,
    required super.courseTimeRemaining,
    required super.activeCaseId,
    required super.activeCaseTitle,
    required super.activeCaseType,
    required super.evidenceCount,
    required super.caseStatus,
    required super.completedObjectives,
    required super.totalObjectives,
    required super.weeklyCoursesCompleted,
    required super.weeklyCasesSolved,
    required super.weeklyHoursPracticed,
    required super.weeklyXpEarned,
    required super.dailyXpData,
    required super.achievements,
    required super.notifications,
    required super.recentActivities,
  });

  factory MissionControlModel.fromJson(Map<String, dynamic> json) {
    final rawStats = json['user_stats'] as Map<String, dynamic>?;
    return MissionControlModel(
      userName: json['user_name'] as String? ??
          rawStats?['name'] as String? ??
          'Analyst',
      userAvatarUrl: json['user_avatar_url'] as String? ??
          rawStats?['avatarUrl'] as String? ??
          '',
      rankTitle: json['rank_title'] as String? ??
          rawStats?['rank'] as String? ??
          'Trainee',
      xpPoints: json['xp_points'] as int? ??
          (rawStats?['totalXp'] as num?)?.toInt() ??
          0,
      userLevel: json['user_level'] as int? ??
          (rawStats?['level'] as num?)?.toInt() ??
          1,
      nextLevelXp: json['next_level_xp'] as int? ??
          (rawStats?['nextLevelXp'] as num?)?.toInt() ??
          500,
      overallThreatLevel: json['overall_threat_level'] as String? ?? 'ACTIVE',
      securityScore: json['security_score'] as int? ??
          (rawStats?['securityScore'] as num?)?.toInt() ??
          0,
      todayRiskMessage:
          json['today_risk_message'] as String? ?? 'Operational Ready',
      currentMissionTitle: json['current_mission_title'] as String? ?? '',
      missionEstimatedMinutes: json['mission_estimated_minutes'] as int? ?? 0,
      missionDifficulty: json['mission_difficulty'] as String? ?? '',
      missionProgress: (json['mission_progress'] as num?)?.toDouble() ?? 0.0,
      isMissionCompleted: json['is_mission_completed'] as bool? ?? false,
      currentCourseTitle: json['current_course_title'] as String? ?? '',
      currentModuleTitle: json['current_module_title'] as String? ?? '',
      courseCompletionPercentage:
          (json['course_completion_percentage'] as num?)?.toDouble() ?? 0.0,
      courseTimeRemaining: json['course_time_remaining'] as String? ?? '',
      activeCaseId: (json['active_case_id'] ?? '').toString(),
      activeCaseTitle: json['active_case_title'] as String? ?? '',
      activeCaseType: json['active_case_type'] as String? ?? '',
      evidenceCount: json['evidence_count'] as int? ?? 0,
      caseStatus: json['case_status'] as String? ?? 'PENDING',
      completedObjectives: json['completed_objectives'] as int? ?? 0,
      totalObjectives: json['total_objectives'] as int? ?? 0,
      weeklyCoursesCompleted: json['weekly_courses_completed'] as int? ?? 0,
      weeklyCasesSolved: json['weekly_cases_solved'] as int? ?? 0,
      weeklyHoursPracticed:
          (json['weekly_hours_practiced'] as num?)?.toDouble() ?? 0.0,
      weeklyXpEarned: json['weekly_xp_earned'] as int? ?? 0,
      dailyXpData:
          (json['daily_xp_data'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const [0, 0, 0, 0, 0, 0, 0],
      achievements:
          (json['achievements'] as List<dynamic>?)
              ?.map((e) => AchievementItemModel.fromJson(e))
              .toList() ??
          const [],
      notifications:
          (json['notifications'] as List<dynamic>?)
              ?.map((e) => DashboardNotificationModel.fromJson(e))
              .toList() ??
          const [],
      recentActivities:
          (json['recent_activities'] as List<dynamic>?)
              ?.map((e) => DashboardActivityModel.fromJson(e))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_name': userName,
      'user_avatar_url': userAvatarUrl,
      'rank_title': rankTitle,
      'xp_points': xpPoints,
      'user_level': userLevel,
      'next_level_xp': nextLevelXp,
      'overall_threat_level': overallThreatLevel,
      'security_score': securityScore,
      'today_risk_message': todayRiskMessage,
      'current_mission_title': currentMissionTitle,
      'mission_estimated_minutes': missionEstimatedMinutes,
      'mission_difficulty': missionDifficulty,
      'mission_progress': missionProgress,
      'is_mission_completed': isMissionCompleted,
      'current_course_title': currentCourseTitle,
      'current_module_title': currentModuleTitle,
      'course_completion_percentage': courseCompletionPercentage,
      'course_time_remaining': courseTimeRemaining,
      'active_case_id': activeCaseId,
      'active_case_title': activeCaseTitle,
      'active_case_type': activeCaseType,
      'evidence_count': evidenceCount,
      'case_status': caseStatus,
      'completed_objectives': completedObjectives,
      'total_objectives': totalObjectives,
      'weekly_courses_completed': weeklyCoursesCompleted,
      'weekly_cases_solved': weeklyCasesSolved,
      'weekly_hours_practiced': weeklyHoursPracticed,
      'weekly_xp_earned': weeklyXpEarned,
      'daily_xp_data': dailyXpData,
    };
  }

}

class AchievementItemModel {
  static AchievementItem fromJson(Map<String, dynamic> json) {
    return AchievementItem(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconName: json['icon_name'] as String? ?? 'shield',
      xpReward: json['xp_reward'] as int? ?? 100,
      isUnlocked: json['is_unlocked'] as bool? ?? false,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DashboardNotificationModel {
  static DashboardNotification fromJson(Map<String, dynamic> json) {
    return DashboardNotification(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? '',
      isUnread: json['is_unread'] as bool? ?? false,
      type: json['type'] as String? ?? 'info',
    );
  }
}

class DashboardActivityModel {
  static DashboardActivity fromJson(Map<String, dynamic> json) {
    return DashboardActivity(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? '',
      type: json['type'] as String? ?? 'general',
      iconName: json['icon_name'] as String? ?? 'info',
    );
  }
}
