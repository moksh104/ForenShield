# ForenShield Dart Models/Entities & Riverpod Providers

## 1. Model & Entity Classes (by Feature)

### `academy`
- **`ModuleModel`** (`features/academy/data/models/course_model.dart`): _(no simple fields detected)_
- **`CourseModel`** (`features/academy/data/models/course_model.dart`): _(no simple fields detected)_
- **`LessonChecklistItemModel`** (`features/academy/data/models/lesson_model.dart`): _(no simple fields detected)_
- **`LessonModel`** (`features/academy/data/models/lesson_model.dart`): _(no simple fields detected)_
- **`QuizQuestionModel`** (`features/academy/data/models/quiz_model.dart`): _(no simple fields detected)_
- **`QuizModel`** (`features/academy/data/models/quiz_model.dart`): _(no simple fields detected)_
- **`ModuleEntity`** (`features/academy/domain/entities/course_entity.dart`): `String id`, `String title`, `String description`, `List<LessonEntity> lessons`, `int order`, `int get completedLessonsCount`, `double get progress`, `List<Object?> get props`
- **`CourseEntity`** (`features/academy/domain/entities/course_entity.dart`): `String id`, `String title`, `String description`, `String category`, `String difficulty`, `int durationMinutes`, `String instructorName`, `String thumbnailUrl`, `List<String> prerequisites`, `List<String> learningOutcomes`, `List<ModuleEntity> modules`, `bool isEnrolled`, `double completionPercentage`, `int totalXp`, `QuizEntity? quiz`, `List<Object?> get props`
- **`LessonChecklistItemEntity`** (`features/academy/domain/entities/lesson_entity.dart`): `String id`, `String label`, `bool isChecked`, `List<Object?> get props`
- **`LessonEntity`** (`features/academy/domain/entities/lesson_entity.dart`): `String id`, `String title`, `int durationMinutes`, `String contentType`, `String contentText`, `String? imageUrl`, `String? codeSnippet`, `String? codeLanguage`, `List<LessonChecklistItemEntity> checklist`, `bool isCompleted`, `int order`, `String? quizId`, `List<Object?> get props`
- **`QuizQuestionEntity`** (`features/academy/domain/entities/quiz_entity.dart`): `String id`, `String questionText`, `List<String> options`, `int correctOptionIndex`, `String explanation`, `List<Object?> get props`
- **`QuizEntity`** (`features/academy/domain/entities/quiz_entity.dart`): `String id`, `String title`, `int passingScorePercent`, `List<QuizQuestionEntity> questions`, `List<Object?> get props`
- **`CourseModel`** (`features/academy/models/course_model.dart`): `String id`, `String title`, `String description`, `String? thumbnailUrl`, `CourseDifficulty difficulty`, `int totalXp`, `List<ModuleModel> modules`, `int estimatedMinutes`, `bool isEnrolled`, `int completedModules`, `int get totalModules`, `double get progress`
- **`LessonModel`** (`features/academy/models/lesson_model.dart`): `String id`, `String title`, `String description`, `int durationMinutes`, `String contentType`, `int order`, `bool isCompleted`, `bool isLocked`, `int xpReward`
- **`LessonProgressModel`** (`features/academy/models/lesson_progress_model.dart`): `String lessonId`, `String moduleId`, `String courseId`, `bool isCompleted`, `double contentProgress`, `DateTime? lastAccessedAt`, `DateTime? completedAt`
- **`MitreTechniqueModel`** (`features/academy/models/mitre_technique_model.dart`): `CourseEntity course`, `String techniqueId`, `String tactic`, `String platform`
- **`ModuleModel`** (`features/academy/models/module_model.dart`): `String id`, `String title`, `String description`, `List<LessonModel> lessons`, `int order`, `bool isCompleted`, `int completedLessons`, `int get totalLessons`, `double get progress`

### `achievements`
- **`AchievementModel`** (`features/achievements/data/models/achievement_model.dart`): `int id`, `String code`, `String title`, `String description`, `String icon`, `String category`, `int xpReward`, `AchievementRarity rarity`, `String targetMetric`, `int threshold`, `int progress`, `bool isCompleted`, `DateTime? unlockedAt`

### `authentication`
- **`AuthResponse`** (`features/authentication/models/auth_response.dart`): `String accessToken`, `String refreshToken`, `UserModel user`
- **`AuthStateModel`** (`features/authentication/models/auth_state_model.dart`): `AuthStatus status`, `UserModel? user`, `String? error`, ` user`, ` error`, `bool get isAuthenticated`, ` status`
- **`LoginRequest`** (`features/authentication/models/login_request.dart`): `String email`, `String password`

### `core`
- **`ApiResponse`** (`core/models/api_response.dart`): `T? data`, `String? message`, `int status`, `bool get isSuccess`, `List<Object?> get props`
- **`AppUser`** (`core/models/app_user.dart`): `String id`, `String name`, `String email`, `String? avatarUrl`, `String role`, `List<Object?> get props`
- **`Failure`** (`core/models/failure.dart`): `String message`, `String? code`, `dynamic exception`, `StackTrace? stackTrace`, `List<Object?> get props`
- **`PaginatedResponse`** (`core/models/paginated_response.dart`): `List<T> data`, `Pagination pagination`, `List<Object?> get props`
- **`Pagination`** (`core/models/pagination.dart`): `int currentPage`, `int totalPages`, `int itemsPerPage`, `int totalItems`, `bool get hasNextPage`, `List<Object?> get props`
- **`AuthResponseModel`** (`models/auth_response_model.dart`): `String accessToken`, `String refreshToken`, `UserModel user`, `List<Object?> get props`
- **`TokenPairModel`** (`models/token_pair_model.dart`): `String accessToken`, `String refreshToken`, `List<Object?> get props`
- **`UserModel`** (`models/user_model.dart`): `String id`, `String email`, `String displayName`, `String? avatarUrl`, `int totalXp`, `String rank`, `int currentStreak`, `DateTime createdAt`, `List<Object?> get props`

### `investigation`
- **`SuspectModel`** (`features/investigation/data/models/case_model.dart`): _(no simple fields detected)_
- **`CaseModel`** (`features/investigation/data/models/case_model.dart`): _(no simple fields detected)_
- **`EvidenceModel`** (`features/investigation/data/models/evidence_model.dart`): `Map<String, dynamic> rawMeta`, ` rawMeta`
- **`TimelineEventModel`** (`features/investigation/data/models/timeline_model.dart`): _(no simple fields detected)_
- **`VerdictModel`** (`features/investigation/data/models/verdict_model.dart`): _(no simple fields detected)_
- **`VerdictResult`** (`features/investigation/data/models/verdict_result_model.dart`): `String verdictStatus`, `int score`, `bool isCorrect`, `String explanationText`, `int xpEarned`, `int bonusXp`, `bool wasDuplicate`, `List<String> newAchievements`
- **`EvidenceEntity`** (`features/investigation/domain/entities/evidence_entity.dart`): `String id`, `String title`, `String type`, `String? fileUrl`, `String contentText`, `Map<String, String> metadataMap`, `bool isReviewed`, `String timestamp`, `List<Object?> get props`
- **`SuspectEntity`** (`features/investigation/domain/entities/investigation_entity.dart`): `String id`, `String name`, `String role`, `String avatarUrl`, `String ipAddress`, `String status`, `List<Object?> get props`
- **`InvestigationEntity`** (`features/investigation/domain/entities/investigation_entity.dart`): `String id`, `String caseCode`, `String title`, `String description`, `String priority`, `String difficulty`, `String status`, `String assignedDate`, `double progress`, `int? evidenceCount`, `List<EvidenceEntity> evidenceList`, `List<TimelineEventEntity> timeline`, `List<SuspectEntity> suspects`, `String notes`, `List<String> objectives`, `VerdictEntity? verdict`, `bool get isSolved`, `int get effectiveEvidenceCount`, `List<Object?> get props`
- **`TimelineEventEntity`** (`features/investigation/domain/entities/timeline_entity.dart`): `String id`, `String title`, `String description`, `String timestamp`, `String category`, `String severity`, `bool isExpanded`, `List<Object?> get props`
- **`VerdictEntity`** (`features/investigation/domain/entities/verdict_entity.dart`): `String id`, `String caseId`, `String summaryText`, `List<String> options`, `String explanationText`, `int xpReward`, `List<Object?> get props`
- **`VirusTotalModel`** (`features/investigation/models/virus_total_model.dart`): `String detectionRatio`, `String riskLevel`, `String fileHash`, `String fileType`, `String fileSize`, `String firstSeen`, `String lastAnalysis`, `String malicious`, `String suspicious`, `String harmless`, `String undetected`, `String reputation`

### `leaderboard`
- **`LeaderboardEntryModel`** (`features/leaderboard/data/models/leaderboard_entry_model.dart`): `int userId`, `String username`, `int xp`, `int rank`, `int completedCourses`, `int completedCases`, `int streak`, `String? avatarUrl`, `DateTime? lastActivity`
- **`XpConfig`** (`features/leaderboard/data/models/xp_config.dart`): `static const int lessonComplete`, `static const int quizPass`, `static const int investigationComplete`, `static const int streakBonus`, `static const int achievementUnlock`, `static const List<int> levelThresholds`

### `mission_control`
- **`CisaKevModel`** (`features/mission_control/data/models/cisa_kev_model.dart`): _(no simple fields detected)_
- **`CisaKevResponse`** (`features/mission_control/data/models/cisa_kev_model.dart`): `bool success`, `int total`, `int count`, `int cacheAgeSeconds`, `bool fromCache`, `List<CisaKevModel> vulnerabilities`
- **`MissionControlModel`** (`features/mission_control/data/models/mission_control_model.dart`): _(no simple fields detected)_
- **`AchievementItemModel`** (`features/mission_control/data/models/mission_control_model.dart`): _(no simple fields detected)_
- **`DashboardNotificationModel`** (`features/mission_control/data/models/mission_control_model.dart`): _(no simple fields detected)_
- **`DashboardActivityModel`** (`features/mission_control/data/models/mission_control_model.dart`): _(no simple fields detected)_
- **`CisaKevEntry`** (`features/mission_control/domain/entities/cisa_kev_entity.dart`): `String cveId`, `String vendor`, `String product`, `String vulnerabilityName`, `String severity`, `String dateAdded`, `String requiredAction`, `String dueDate`, `String knownRansomware`, `List<Object?> get props`
- **`AchievementItem`** (`features/mission_control/domain/entities/mission_control_entity.dart`): `String id`, `String title`, `String description`, `String iconName`, `int xpReward`, `bool isUnlocked`, `double progress`, `List<Object?> get props`
- **`DashboardNotification`** (`features/mission_control/domain/entities/mission_control_entity.dart`): `String id`, `String title`, `String message`, `String timestamp`, `bool isUnread`, `String type`, `List<Object?> get props`
- **`DashboardActivity`** (`features/mission_control/domain/entities/mission_control_entity.dart`): `String id`, `String title`, `String subtitle`, `String timestamp`, `String type`, `String iconName`, `List<Object?> get props`
- **`MissionControlEntity`** (`features/mission_control/domain/entities/mission_control_entity.dart`): `String userName`, `String userAvatarUrl`, `String rankTitle`, `int xpPoints`, `int userLevel`, `int nextLevelXp`, `String overallThreatLevel`, `int securityScore`, `String todayRiskMessage`, `String currentMissionTitle`, `int missionEstimatedMinutes`, `String missionDifficulty`, `double missionProgress`, `bool isMissionCompleted`, `String currentCourseTitle`, `String currentModuleTitle`, `double courseCompletionPercentage`, `String courseTimeRemaining`, `String activeCaseId`, `String activeCaseTitle`, `String activeCaseType`, `int evidenceCount`, `String caseStatus`, `int completedObjectives`, `int totalObjectives`

### `notifications`
- **`NotificationModel`** (`features/notifications/data/models/notification_model.dart`): `int id`, `int userId`, `String title`, `String message`, `String type`, `bool isRead`, `DateTime createdAt`, `List<Object?> get props`

### `onboarding`
- **`OnboardingPageModel`** (`features/onboarding/models/onboarding_page_model.dart`): `String categoryLabel`, `String headline`, `String supportingLine1`, `String supportingLine2`, `String primaryCta`, `String secondaryCta`, `bool showSkip`, `int accentColorValue`, `List<Object?> get props`

### `profile`
- **`UserStatsModel`** (`features/profile/data/models/profile_model.dart`): _(no simple fields detected)_
- **`AchievementBadgeModel`** (`features/profile/data/models/profile_model.dart`): _(no simple fields detected)_
- **`XpHistoryItemModel`** (`features/profile/data/models/profile_model.dart`): _(no simple fields detected)_
- **`ProfileModel`** (`features/profile/data/models/profile_model.dart`): _(no simple fields detected)_
- **`UserStatsEntity`** (`features/profile/domain/entities/profile_entity.dart`): `double totalLearningHours`, `int casesSolved`, `int coursesCompleted`, `int currentStreakDays`, `int securityScore`, `int coursesEnrolled`, `int lessonsCompleted`, `int evidenceFound`, `int badgesEarned`, `int learningMinutes`, `int investigationMinutes`, `int overallProgress`, `List<Object?> get props`
- **`AchievementBadgeEntity`** (`features/profile/domain/entities/profile_entity.dart`): `String id`, `String title`, `String description`, `String iconName`, `String unlockedDate`, `int xpReward`, `bool isUnlocked`, `List<Object?> get props`
- **`XpHistoryItemEntity`** (`features/profile/domain/entities/profile_entity.dart`): `String id`, `String title`, `String source`, `int xpAmount`, `String timestamp`, `List<Object?> get props`
- **`ProfileEntity`** (`features/profile/domain/entities/profile_entity.dart`): `String id`, `String fullName`, `String email`, `String role`, `String avatarUrl`, `String bio`, `String phone`, `int xpPoints`, `String rankTitle`, `String memberSince`, `String accountStatus`, `int level`, `int nextLevelXp`, `int xpToNextLevel`, `String? nextRank`, `UserStatsEntity stats`, `List<AchievementBadgeEntity> badges`, `List<XpHistoryItemEntity> xpHistory`, `List<Object?> get props`
- **`AchievementBadgeModel`** (`features/profile/models/achievement_models.dart`): `String id`, `String title`, `String description`, `IconData icon`, `bool unlocked`, `double progress`, `Color color`
- **`AchievementsOverview`** (`features/profile/models/achievement_models.dart`): `String rankLabel`, `RankTier rankTier`, `int totalXp`, `int currentLevel`, `int currentXp`, `int xpForNextLevel`, `double levelProgress`, `int currentStreak`, `double completionPercentage`, `List<AchievementBadgeModel> badges`, `int get unlockedBadgeCount`

### `reports`
- **`NvdRecentCve`** (`features/reports/data/models/nvd_model.dart`): `String cveId`, `String description`, `String severity`, `String published`, `List<Object?> get props`
- **`NvdStats`** (`features/reports/data/models/nvd_model.dart`): `int totalCves`, `int critical`, `int high`, `int medium`, `int low`, `List<NvdRecentCve> recentCves`, `bool fromCache`, `int cacheAgeSeconds`, `List<Object?> get props`
- **`NvdModel`** (`features/reports/data/models/nvd_model.dart`): _(no simple fields detected)_
- **`ReportTimelineItem`** (`features/reports/models/report_case.dart`): `String id`, `String title`, `String description`, `String timestamp`, `String category`, `String severity`
- **`ReportEvidenceItem`** (`features/reports/models/report_case.dart`): `String id`, `String title`, `String type`, `String content`, `String timestamp`, `Map<String, dynamic> metadata`
- **`ReportActionItem`** (`features/reports/models/report_case.dart`): `String actionId`, `String actionLabel`, `int scoreDelta`, `String consequence`
- **`ReportVerdictSnapshot`** (`features/reports/models/report_case.dart`): `String summary`, `String rootCause`, `String explanation`, `int score`, `int xpEarned`
- **`ReportCase`** (`features/reports/models/report_case.dart`): `String id`, `String caseNumber`, `String? caseId`, `String? scenarioId`, `String? attemptId`, `String title`, `String category`, `String severity`, `String status`, `String generatedAt`, `String analyst`, `String summary`, `int score`, `int xpEarned`, `List<String> findings`, `List<String> remediationActions`, `List<String> artifacts`, `List<ReportTimelineItem> timeline`, `List<ReportEvidenceItem> evidence`, `List<ReportActionItem> analystActions`, `ReportVerdictSnapshot? verdict`

### `settings`
- **`SettingsModel`** (`features/settings/data/models/settings_model.dart`): `ThemeMode themeMode`, `double fontScale`, `bool pushNotifications`, `bool missionAlerts`, `bool cyberAcademyAlerts`, `bool threatIntelligenceAlerts`, `bool reportsAlerts`, `bool achievementsAlerts`, `bool securityAlerts`, `bool systemNotifications`, `bool soundEnabled`, `bool vibrationEnabled`, `bool emailAlerts`, `bool threatAlerts`, `List<String> topicSubscriptions`, `bool biometricLogin`, `int autoLogoutMinutes`, `bool analyticsEnabled`, `bool crashReports`, `bool usageStatistics`, `bool personalizedRecommendations`, `bool dataSharing`, `bool locationAccess`, `bool cameraPermission`, `bool microphonePermission`
- **`DeviceSessionModel`** (`features/settings/data/models/settings_model.dart`): `String id`, `String deviceName`, `String deviceType`, `String ipAddress`, `String location`, `DateTime lastActive`, `bool isCurrentDevice`
- **`LoginHistoryModel`** (`features/settings/data/models/settings_model.dart`): `String id`, `String ipAddress`, `String location`, `String device`, `DateTime timestamp`, `bool isSuccessful`

### `simulation`
- **`SimulationActionResult`** (`features/simulation/data/models/simulation_action_result_model.dart`): `bool success`, `SimulationAttempt attempt`, `SimulationSelectedAction actionTaken`, `String consequence`, `int scoreDelta`, `List<Map<String, dynamic>> unlockedEvidence`, `SimulationNode nextNode`, `bool isFinished`, `bool isSuccess`, `int xpAwarded`, `InvestigationHandoff? investigationHandoff`
- **`SimulationStartResponse`** (`features/simulation/data/models/simulation_action_result_model.dart`): `bool success`, `bool resumed`, `SimulationAttempt attempt`, `SimulationNode currentNode`, `List<Map<String, dynamic>> discoveredEvidence`
- **`InvestigationHandoff`** (`features/simulation/domain/entities/investigation_handoff.dart`): `String originatingSimulationId`, `String originatingSimulationTitle`, `String? caseId`, `String? caseTitle`, `List<String> discoveredEvidenceIds`, `int finalScore`, `String status`, `String summary`, `DateTime completedAt`
- **`SimulationSelectedAction`** (`features/simulation/domain/entities/simulation_attempt.dart`): `String nodeId`, `String nodeTitle`, `String actionId`, `String actionLabel`, `String actionType`, `String safety`, `int scoreDelta`, `String consequence`, `List<String> evidenceUnlocked`, `DateTime timestamp`
- **`SimulationAttempt`** (`features/simulation/domain/entities/simulation_attempt.dart`): `String id`, `int userId`, `String scenarioId`, `String currentNodeId`, `SimulationAttemptStatus status`, `int score`, `int xpEarned`, `List<SimulationSelectedAction> selectedActions`, `List<String> discoveredEvidenceIds`, `Map<String, dynamic> stateFlags`, `DateTime startedAt`, `DateTime lastActivityAt`, `DateTime? completedAt`
- **`SimulationAction`** (`features/simulation/domain/entities/simulation_node.dart`): `String id`, `String label`, `String description`, `String actionType`, `SimulationActionSafety safety`, `int scoreDelta`, `String consequenceSummary`, `List<String> unlocksEvidenceIds`, `String nextNodeId`
- **`SimulationNode`** (`features/simulation/domain/entities/simulation_node.dart`): `String id`, `SimulationNodeType type`, `String title`, `String narrative`, `Map<String, dynamic> contextData`, `List<SimulationAction> availableActions`, `List<String> evidenceUnlockedOnEnter`, `bool isTerminal`, `bool isSuccess`
- **`SimulationObjective`** (`features/simulation/domain/entities/simulation_scenario.dart`): `String id`, `String title`, `String description`, `String targetCommandKeyword`, `String hint`, `bool isCompleted`
- **`SimulationActiveAttempt`** (`features/simulation/domain/entities/simulation_scenario.dart`): `String attemptId`, `String currentNodeId`, `int score`, `String status`
- **`SimulationScenario`** (`features/simulation/domain/entities/simulation_scenario.dart`): `String id`, `String title`, `String description`, `ScenarioCategory category`, `ScenarioDifficulty difficulty`, `int estimatedMinutes`, `int xpReward`, `int passingScore`, `String entryNodeId`, `String? investigationCaseId`, `List<String> initialTerminalHistory`, `List<SimulationObjective> objectives`, `bool isCompleted`, `SimulationActiveAttempt? activeAttempt`

## 2. Riverpod Providers (by Feature)

### `academy`
- **`courseRemoteDataSourceProvider`** — `Provider<CourseRemoteDataSource>` (`features/academy/presentation/providers/course_provider.dart`)
- **`courseRepositoryProvider`** — `Provider<CourseRepository>` (`features/academy/presentation/providers/course_provider.dart`)
- **`loadCoursesUseCaseProvider`** — `Provider<LoadCoursesUseCase>` (`features/academy/presentation/providers/course_provider.dart`)
- **`loadLessonUseCaseProvider`** — `Provider<LoadLessonUseCase>` (`features/academy/presentation/providers/course_provider.dart`)
- **`submitQuizUseCaseProvider`** — `Provider<SubmitQuizUseCase>` (`features/academy/presentation/providers/course_provider.dart`)
- **`courseProvider`** — `StateNotifierProvider<CourseNotifier, CourseState>` (`features/academy/presentation/providers/course_provider.dart`)
- **`academyRemoteDataSourceProvider`** — `Provider<AcademyRemoteDataSource>` (`features/academy/providers/academy_providers.dart`)
- **`academyRepositoryProvider`** — `Provider<AcademyRepository>` (`features/academy/providers/academy_providers.dart`)
- **`coursesProvider`** — `FutureProvider.autoDispose<Result<List<CourseModel>>>` (`features/academy/providers/lesson_providers.dart`)
- **`courseDetailProvider`** — `FutureProvider.autoDispose
    .family<Result<CourseModel>, String>` (`features/academy/providers/lesson_providers.dart`)
- **`lessonDetailProvider`** — `FutureProvider.autoDispose
    .family<Result<LessonModel>, String>` (`features/academy/providers/lesson_providers.dart`)
- **`userProgressProvider`** — `FutureProvider.autoDispose<Result<List<LessonProgressModel>>>` (`features/academy/providers/lesson_providers.dart`)
- **`mitreRemoteDataSourceProvider`** — `Provider<MitreRemoteDataSource>` (`features/academy/providers/mitre_provider.dart`)
- **`mitreRepositoryProvider`** — `Provider<MitreRepository>` (`features/academy/providers/mitre_provider.dart`)
- **`mitreProvider`** — `StateNotifierProvider.autoDispose<MitreNotifier, MitreState>` (`features/academy/providers/mitre_provider.dart`)

### `achievements`
- **`achievementDataSourceProvider`** — `Provider<AchievementRemoteDataSource>` (`features/achievements/providers/achievement_providers.dart`)
- **`achievementRepositoryProvider`** — `Provider<AchievementRepository>` (`features/achievements/providers/achievement_providers.dart`)
- **`achievementProvider`** — `AutoDisposeAsyncNotifierProviderFamily<
      AchievementNotifier,
      List<AchievementModel>,
      AchievementNotifierArgs
    >` (`features/achievements/providers/achievement_providers.dart`)

### `authentication`
- **`authProvider`** — `StateNotifierProvider<AuthNotifier, AuthState>` (`features/authentication/providers/auth_provider.dart`)
- **`authServiceProvider`** — `Provider<AuthService>` (`features/authentication/providers/auth_providers.dart`)
- **`authRemoteDataSourceProvider`** — `Provider<AuthRemoteDataSource>` (`features/authentication/providers/auth_providers.dart`)
- **`authRepositoryProvider`** — `Provider<AuthRepository>` (`features/authentication/providers/auth_providers.dart`)
- **`authStateProvider`** — `AsyncNotifierProvider<AuthStateNotifier, UserModel` (`features/authentication/providers/auth_state_provider.dart`)
- **`authStatusProvider`** — `Provider<AuthStatus>` (`features/authentication/providers/auth_status_provider.dart`)

### `core`
- **`localizationServiceProvider`** — `NotifierProvider<LocalizationService, Locale>` (`core/localization/localization_service.dart`)
- **`sharedPreferencesProvider`** — `FutureProvider<SharedPreferences>` (`core/providers/app_preferences_provider.dart`)
- **`hasSeenOnboardingProvider`** — `FutureProvider<bool>` (`core/providers/app_preferences_provider.dart`)
- **`markOnboardingCompleteProvider`** — `Provider<Future<void> Function` (`core/providers/app_preferences_provider.dart`)
- **`storageServiceProvider`** — `Provider<StorageService>` (`core/providers/core_providers.dart`)
- **`apiClientProvider`** — `Provider<ApiClient>` (`core/providers/core_providers.dart`)
- **`analyticsServiceProvider`** — `Provider<AnalyticsService>` (`core/services/analytics_service.dart`)
- **`connectivityServiceProvider`** — `Provider<ConnectivityService>` (`core/services/connectivity_service.dart`)
- **`deviceInfoServiceProvider`** — `Provider<DeviceInfoService>` (`core/services/device_info_service.dart`)
- **`networkServiceProvider`** — `Provider<NetworkService>` (`core/services/network_service.dart`)
- **`permissionServiceProvider`** — `Provider<PermissionService>` (`core/services/permission_service.dart`)
- **`uploadServiceProvider`** — `Provider<UploadService>` (`core/services/upload_service.dart`)
- **`appRouterProvider`** — `Provider<GoRouter>` (`routes/app_router.dart`)
- **`routerNotifierProvider`** — `Provider<RouterNotifier>` (`routes/router_notifier.dart`)

### `investigation`
- **`investigationRemoteDataSourceProvider`** — `Provider<InvestigationRemoteDataSource>` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`investigationRepositoryProvider`** — `Provider<InvestigationRepository>` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`loadCasesUseCaseProvider`** — `Provider<LoadCasesUseCase>` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`loadEvidenceUseCaseProvider`** — `Provider<LoadEvidenceUseCase>` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`submitVerdictUseCaseProvider`** — `Provider<SubmitVerdictUseCase>` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`investigationProvider`** — `StateNotifierProvider<
      InvestigationNotifier,
      InvestigationState
    >` (`features/investigation/presentation/providers/investigation_provider.dart`)
- **`virusTotalRemoteDataSourceProvider`** — `Provider<VirusTotalRemoteDataSource>` (`features/investigation/providers/virus_total_provider.dart`)
- **`virusTotalRepositoryProvider`** — `Provider<VirusTotalRepository>` (`features/investigation/providers/virus_total_provider.dart`)
- **`virusTotalProvider`** — `AutoDisposeFutureProvider.family<VirusTotalModel, String>` (`features/investigation/providers/virus_total_provider.dart`)

### `leaderboard`
- **`leaderboardDataSourceProvider`** — `Provider<LeaderboardRemoteDataSource>` (`features/leaderboard/providers/leaderboard_providers.dart`)
- **`leaderboardRepositoryProvider`** — `Provider<LeaderboardRepository>` (`features/leaderboard/providers/leaderboard_providers.dart`)
- **`leaderboardProvider`** — `AutoDisposeAsyncNotifierProviderFamily<
      LeaderboardNotifier,
      List<LeaderboardEntryModel>,
      LeaderboardNotifierArgs
    >` (`features/leaderboard/providers/leaderboard_providers.dart`)
- **`profileRankProvider`** — `FutureProvider.autoDispose<LeaderboardProfileResult>` (`features/leaderboard/providers/leaderboard_providers.dart`)

### `mission_control`
- **`missionControlRemoteDataSourceProvider`** — `Provider<MissionControlRemoteDataSource>` (`features/mission_control/presentation/providers/mission_control_provider.dart`)
- **`missionControlRepositoryProvider`** — `Provider<MissionControlRepository>` (`features/mission_control/presentation/providers/mission_control_provider.dart`)
- **`loadDashboardUseCaseProvider`** — `Provider<LoadDashboardUseCase>` (`features/mission_control/presentation/providers/mission_control_provider.dart`)
- **`missionControlProvider`** — `StateNotifierProvider<
      MissionControlNotifier,
      MissionControlState
    >` (`features/mission_control/presentation/providers/mission_control_provider.dart`)
- **`recentActivityProvider`** — `FutureProvider.autoDispose<List<RecentActivityItem>>` (`features/mission_control/presentation/providers/recent_activity_provider.dart`)
- **`cisaKevRemoteDataSourceProvider`** — `Provider<CisaKevRemoteDataSource>` (`features/mission_control/providers/cisa_kev_provider.dart`)
- **`cisaKevRepositoryProvider`** — `Provider<CisaKevRepository>` (`features/mission_control/providers/cisa_kev_provider.dart`)
- **`cisaKevProvider`** — `StateNotifierProvider<CisaKevNotifier, CisaKevState>` (`features/mission_control/providers/cisa_kev_provider.dart`)

### `notifications`
- **`notificationDataSourceProvider`** — `Provider<NotificationRemoteDataSource>` (`features/notifications/presentation/providers/notification_providers.dart`)
- **`notificationRepositoryProvider`** — `Provider<NotificationRepository>` (`features/notifications/presentation/providers/notification_providers.dart`)
- **`notificationStateProvider`** — `StateNotifierProvider<NotificationNotifier, NotificationState>` (`features/notifications/presentation/providers/notification_providers.dart`)
- **`unreadNotificationCountProvider`** — `Provider<int>` (`features/notifications/presentation/providers/notification_providers.dart`)

### `onboarding`
- **`onboardingProvider`** — `NotifierProvider<OnboardingNotifier, OnboardingState>` (`features/onboarding/providers/onboarding_provider.dart`)

### `profile`
- **`profileRemoteDataSourceProvider`** — `Provider<ProfileRemoteDataSource>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`profileRepositoryProvider`** — `Provider<ProfileRepository>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`loadProfileUseCaseProvider`** — `Provider<LoadProfileUseCase>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`updateProfileUseCaseProvider`** — `Provider<UpdateProfileUseCase>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`logoutUseCaseProvider`** — `Provider<LogoutUseCase>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`profileProvider`** — `StateNotifierProvider<ProfileNotifier, ProfileState>` (`features/profile/presentation/providers/profile_provider.dart`)
- **`achievementsProvider`** — `Provider<AchievementsOverview>` (`features/profile/providers/achievement_providers.dart`)

### `reports`
- **`nvdRemoteDataSourceProvider`** — `Provider<NvdRemoteDataSource>` (`features/reports/providers/nvd_provider.dart`)
- **`nvdRepositoryProvider`** — `Provider<NvdRepositoryImpl>` (`features/reports/providers/nvd_provider.dart`)
- **`nvdProvider`** — `StateNotifierProvider.autoDispose<NvdNotifier, NvdState>` (`features/reports/providers/nvd_provider.dart`)
- **`reportsRemoteDataSourceProvider`** — `Provider<ReportsRemoteDataSource>` (`features/reports/providers/reports_provider.dart`)
- **`reportsProvider`** — `StateNotifierProvider.autoDispose<ReportsNotifier, List<ReportCase>>` (`features/reports/providers/reports_provider.dart`)
- **`reportByIdProvider`** — `Provider.family<ReportCase` (`features/reports/providers/reports_provider.dart`)
- **`reportDetailAsyncProvider`** — `FutureProvider.family<ReportCase, String>` (`features/reports/providers/reports_provider.dart`)

### `settings`
- **`settingsApiServiceProvider`** — `Provider<SettingsApiService>` (`features/settings/presentation/providers/device_management_provider.dart`)
- **`deviceSessionsProvider`** — `FutureProvider.autoDispose<List<DeviceSessionModel>>` (`features/settings/presentation/providers/device_management_provider.dart`)
- **`revokeDeviceProvider`** — `FutureProvider.family.autoDispose<void, String>` (`features/settings/presentation/providers/device_management_provider.dart`)
- **`loginHistoryProvider`** — `AutoDisposeAsyncNotifierProvider<
      LoginHistoryNotifier,
      List<LoginHistoryModel>
    >` (`features/settings/presentation/providers/login_history_provider.dart`)
- **`settingsProvider`** — `StateNotifierProvider<SettingsNotifier, SettingsModel>` (`features/settings/presentation/providers/settings_provider.dart`)
- **`themeModeProvider`** — `Provider<ThemeMode>` (`features/settings/presentation/providers/settings_provider.dart`)
- **`fontScaleProvider`** — `Provider<double>` (`features/settings/presentation/providers/settings_provider.dart`)

### `simulation`
- **`terminalRunnerProvider`** — `StateNotifierProvider.family<
    TerminalRunnerNotifier, TerminalRunnerState, String>` (`features/simulation/presentation/pages/terminal_runner_screen.dart`)
- **`simulationRemoteDataSourceProvider`** — `Provider<SimulationRemoteDataSource>` (`features/simulation/providers/simulation_provider.dart`)
- **`simulationRepositoryProvider`** — `Provider<SimulationRepository>` (`features/simulation/providers/simulation_provider.dart`)
- **`simulationScenariosProvider`** — `FutureProvider<List<SimulationScenario>>` (`features/simulation/providers/simulation_provider.dart`)
- **`simulationRunnerProvider`** — `StateNotifierProvider.family<
      SimulationRunnerNotifier,
      SimulationRunnerState,
      String
    >` (`features/simulation/providers/simulation_runner_notifier.dart`)

### `splash`
- **`serverWarmUpProvider`** — `Provider<Future<void> Function` (`features/splash/presentation/pages/splash_screen.dart`)

