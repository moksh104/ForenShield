<?php
/**
 * ForenShield — Single Source of Truth for User Stats, Progression & Streak.
 *
 * All progression thresholds, rank names, streak calculation, and aggregate user
 * statistics live here so every API endpoint returns consistent numbers.
 */

if (!defined('FORENSHIELD_PROGRESSION')) {
    define('FORENSHIELD_PROGRESSION', [
        ['level' => 1, 'xp' => 0,    'rank' => 'Trainee'],
        ['level' => 2, 'xp' => 500,  'rank' => 'Analyst'],
        ['level' => 3, 'xp' => 1000, 'rank' => 'Investigator'],
        ['level' => 4, 'xp' => 1500, 'rank' => 'Specialist'],
        ['level' => 5, 'xp' => 2000, 'rank' => 'Senior Analyst'],
        ['level' => 6, 'xp' => 2500, 'rank' => 'Master Investigator'],
        ['level' => 7, 'xp' => 5000, 'rank' => 'Chief Forensic Officer'],
    ]);
}

function getProgressionThresholds(): array
{
    return FORENSHIELD_PROGRESSION;
}

/**
 * Single authoritative level/rank calculation used across endpoints & notifications.
 */
function computeProgression(int $xp): array
{
    $tiers = FORENSHIELD_PROGRESSION;
    $current = $tiers[0];
    $next = $tiers[1] ?? null;

    foreach ($tiers as $idx => $tier) {
        if ($xp >= $tier['xp']) {
            $current = $tier;
            $next = $tiers[$idx + 1] ?? null;
        } else {
            break;
        }
    }

    $nextLevelXp = $next ? (int)$next['xp'] : (int)$current['xp'];
    $xpToNextLevel = $next ? max(0, $nextLevelXp - $xp) : 0;

    return [
        'level' => (int)$current['level'],
        'rank' => (string)$current['rank'],
        'xpToNextLevel' => $xpToNextLevel,
        'nextRank' => $next ? (string)$next['rank'] : null,
        'nextLevelXp' => $nextLevelXp,
        'currentTierXp' => (int)$current['xp'],
    ];
}

function getLevelForXp(int $xp): int
{
    return computeProgression($xp)['level'];
}

function getRankTitleForLevel(int $level): string
{
    foreach (FORENSHIELD_PROGRESSION as $tier) {
        if ((int)$tier['level'] === $level) {
            return (string)$tier['rank'];
        }
    }
    return 'Trainee';
}

function getNextLevelXp(int $level): int
{
    foreach (FORENSHIELD_PROGRESSION as $tier) {
        if ((int)$tier['level'] === $level + 1) {
            return (int)$tier['xp'];
        }
    }
    $last = end(FORENSHIELD_PROGRESSION);
    return (int)$last['xp'];
}

/**
 * Compute consecutive active days ending today (or yesterday) strictly from daily_activity.
 */
function computeStreakFromDailyActivity(PDO $pdo, int $userId): int
{
    $stmt = $pdo->prepare("
        SELECT DISTINCT TO_CHAR(date::date, 'YYYY-MM-DD') AS activity_day
        FROM daily_activity
        WHERE user_id = :uid
          AND (xp_earned > 0 OR courses_completed > 0 OR cases_completed > 0 OR reports_completed > 0 OR streak_increment > 0)
        ORDER BY activity_day DESC
    ");
    $stmt->execute(['uid' => $userId]);
    $days = $stmt->fetchAll(PDO::FETCH_COLUMN);

    if (empty($days)) {
        return 0;
    }

    $today = new DateTimeImmutable('today');
    $yesterday = $today->modify('-1 day');
    $daySet = array_flip($days);

    if (isset($daySet[$today->format('Y-m-d')])) {
        $cursor = $today;
    } elseif (isset($daySet[$yesterday->format('Y-m-d')])) {
        $cursor = $yesterday;
    } else {
        return 0;
    }

    $streak = 0;
    while (isset($daySet[$cursor->format('Y-m-d')])) {
        $streak++;
        $cursor = $cursor->modify('-1 day');
    }

    return $streak;
}

/**
 * Single authoritative aggregate stats for a user from PostgreSQL.
 */
function getUserStats(PDO $pdo, int $userId): array
{
    $userStmt = $pdo->prepare("
        SELECT
            COALESCE(NULLIF(TRIM(u.full_name), ''), SPLIT_PART(u.email, '@', 1), 'Analyst') AS name,
            u.avatar_url,
            COALESCE(ls.total_xp, 0) AS total_xp
        FROM users u
        LEFT JOIN leaderboard_stats ls ON ls.user_id = u.id
        WHERE u.id = :uid
        LIMIT 1
    ");
    $userStmt->execute(['uid' => $userId]);
    $userRow = $userStmt->fetch(PDO::FETCH_ASSOC);

    $name = $userRow ? (string)$userRow['name'] : 'Analyst';
    $avatarUrl = $userRow['avatar_url'] ?? null;
    $totalXp = $userRow ? (int)$userRow['total_xp'] : 0;

    $progression = computeProgression($totalXp);
    $streak = computeStreakFromDailyActivity($pdo, $userId);

    // Academy counts
    $courseStmt = $pdo->prepare("
        SELECT
            COUNT(*) FILTER (WHERE is_enrolled = true OR COALESCE(completion_percentage, 0) > 0) AS enrolled,
            COUNT(*) FILTER (WHERE completed_at IS NOT NULL OR COALESCE(completion_percentage, 0) >= 100) AS completed,
            COALESCE(AVG(COALESCE(completion_percentage, 0)) FILTER (WHERE is_enrolled = true OR COALESCE(completion_percentage, 0) > 0), 0) AS avg_pct
        FROM user_course_progress
        WHERE user_id = :uid
    ");
    $courseStmt->execute(['uid' => $userId]);
    $courseRow = $courseStmt->fetch(PDO::FETCH_ASSOC) ?: [];
    $coursesEnrolled = (int)($courseRow['enrolled'] ?? 0);
    $coursesCompleted = (int)($courseRow['completed'] ?? 0);

    $lessonStmt = $pdo->prepare("
        SELECT
            COUNT(*) AS lessons_completed,
            COALESCE(SUM(COALESCE(l.duration_minutes, 10)), 0) AS learning_minutes
        FROM user_lesson_progress ulp
        LEFT JOIN lessons l ON l.id = ulp.lesson_id
        WHERE ulp.user_id = :uid AND ulp.is_completed = true
    ");
    $lessonStmt->execute(['uid' => $userId]);
    $lessonRow = $lessonStmt->fetch(PDO::FETCH_ASSOC) ?: [];
    $lessonsCompleted = (int)($lessonRow['lessons_completed'] ?? 0);
    $learningMinutes = (int)($lessonRow['learning_minutes'] ?? 0);

    // Investigation & simulation counts
    $caseStmt = $pdo->prepare("
        SELECT
            COUNT(*) FILTER (WHERE is_solved = true) AS cases_solved,
            COALESCE(SUM(
                CASE
                    WHEN is_solved = true THEN COALESCE(ev.cnt, 0)
                    ELSE LEAST(COALESCE(ev.cnt, 0), FLOOR(COALESCE(ucp.progress, 0) * COALESCE(ev.cnt, 0)))
                END
            ), 0) AS evidence_found
        FROM user_case_progress ucp
        LEFT JOIN (
            SELECT case_id, COUNT(*) AS cnt
            FROM evidence
            GROUP BY case_id
        ) ev ON ev.case_id = ucp.case_id
        WHERE ucp.user_id = :uid
    ");
    $caseStmt->execute(['uid' => $userId]);
    $caseRow = $caseStmt->fetch(PDO::FETCH_ASSOC) ?: [];
    $casesSolved = (int)($caseRow['cases_solved'] ?? 0);
    $evidenceFound = (int)($caseRow['evidence_found'] ?? 0);

    $scenarioTimeStmt = $pdo->prepare("
        SELECT COALESCE(SUM(
            LEAST(120, GREATEST(1,
                ROUND(EXTRACT(EPOCH FROM (COALESCE(completed_at, last_activity_at, started_at) - started_at)) / 60.0)
            ))
        ), 0) AS sim_minutes
        FROM scenario_attempts
        WHERE user_id = :uid
    ");
    $scenarioTimeStmt->execute(['uid' => $userId]);
    $simMinutes = (int)$scenarioTimeStmt->fetchColumn();
    $investigationMinutes = $simMinutes + ($casesSolved * 15);

    // Badges earned
    $badgeStmt = $pdo->prepare("SELECT COUNT(*) FROM user_achievements WHERE user_id = :uid");
    $badgeStmt->execute(['uid' => $userId]);
    $badgesEarned = (int)$badgeStmt->fetchColumn();

    // Overall progress (0-100) across catalog lessons + cases
    $totalsRow = $pdo->query("
        SELECT
            (SELECT COUNT(*) FROM lessons) AS total_lessons,
            (SELECT COUNT(*) FROM cases) AS total_cases
    ")->fetch(PDO::FETCH_ASSOC) ?: [];
    $totalLessons = max(1, (int)($totalsRow['total_lessons'] ?? 1));
    $totalCases = max(1, (int)($totalsRow['total_cases'] ?? 1));

    $lessonRatio = min(1.0, $lessonsCompleted / $totalLessons);
    $caseRatio = min(1.0, $casesSolved / $totalCases);
    $overallProgress = (int)round((($lessonRatio * 0.5) + ($caseRatio * 0.5)) * 100);
    $securityScore = min(100, (int)round(($overallProgress * 0.6) + (min(1.0, $badgesEarned / 10) * 20) + ($caseRatio * 20)));

    return [
        'name' => $name,
        'avatarUrl' => $avatarUrl,
        'totalXp' => $totalXp,
        'level' => $progression['level'],
        'rank' => $progression['rank'],
        'xpToNextLevel' => $progression['xpToNextLevel'],
        'nextRank' => $progression['nextRank'],
        'nextLevelXp' => $progression['nextLevelXp'],
        'streak' => $streak,
        'coursesEnrolled' => $coursesEnrolled,
        'coursesCompleted' => $coursesCompleted,
        'lessonsCompleted' => $lessonsCompleted,
        'casesSolved' => $casesSolved,
        'evidenceFound' => $evidenceFound,
        'badgesEarned' => $badgesEarned,
        'learningMinutes' => $learningMinutes,
        'investigationMinutes' => $investigationMinutes,
        'overallProgress' => $overallProgress,
        'securityScore' => $securityScore,
    ];
}
