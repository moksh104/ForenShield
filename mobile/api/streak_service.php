<?php

/**
 * ForenShield — Streak Service
 *
 * Utility functions for tracking and updating daily activity streaks from daily_activity.
 */
require_once __DIR__ . '/lib/user_stats.php';

/**
 * Get the current streak for a user.
 */
function getStreak(PDO $pdo, int $userId): int
{
    return computeStreakFromDailyActivity($pdo, $userId);
}

/**
 * Update streak based on last_activity timestamp.
 *
 * If the last activity was yesterday, increment streak.
 * If the last activity was today, no change.
 * If older than yesterday, reset to 1.
 *
 * Returns the updated streak value.
 */
function updateStreak(PDO $pdo, int $userId): int
{
    $newStreak = computeStreakFromDailyActivity($pdo, $userId);

    $pdo->prepare("
        UPDATE leaderboard
        SET streak = :streak, last_activity = NOW()
        WHERE user_id = :user_id
    ")->execute(['streak' => $newStreak, 'user_id' => $userId]);

    $pdo->prepare("
        UPDATE leaderboard_stats
        SET current_streak = :streak
        WHERE user_id = :user_id
    ")->execute(['streak' => $newStreak, 'user_id' => $userId]);

    return $newStreak;
}
