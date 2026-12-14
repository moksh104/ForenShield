<?php

/**
 * ForenShield — Achievements API
 *
 * GET /achievements.php
 *
 * Returns all achievements for the authenticated user (locked and unlocked).
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/lib/user_stats.php';

use Firebase\JWT\JWT;
use Firebase\JWT\Key;

// ── JWT Authentication ─────────────────────────────────────────────

$authorization = '';
$headers = getallheaders();
if (isset($headers['Authorization'])) {
    $authorization = $headers['Authorization'];
} elseif (isset($headers['authorization'])) {
    $authorization = $headers['authorization'];
}

if (!$authorization || !preg_match('/Bearer\s+(\S+)/', $authorization, $matches)) {
    http_response_code(401);
    echo json_encode(['error' => 'Missing or invalid Authorization header.']);
    exit;
}

try {
    $decoded = JWT::decode($matches[1], new Key(JWT_SECRET, 'HS256'));
    $authUserId = (int)($decoded->sub ?? 0);
    if (!$authUserId) throw new Exception('Invalid token payload.');
} catch (Exception $e) {
    http_response_code(401);
    echo json_encode(['error' => 'Invalid or expired token.']);
    exit;
}

// ── Fetch Achievements ─────────────────────────────────────────────

$pdo = getDb();

try {
    $statsStmt = $pdo->prepare('SELECT * FROM leaderboard_stats WHERE user_id = :uid');
    $statsStmt->execute(['uid' => $authUserId]);
    $stats = $statsStmt->fetch(PDO::FETCH_ASSOC) ?: [];
    $userStats = getUserStats($pdo, (int)$authUserId);
    $stats['total_xp'] = $userStats['totalXp'];
    $stats['current_streak'] = $userStats['streak'];
    $stats['investigations_completed'] = $userStats['casesSolved'];
    $stats['courses_completed'] = $userStats['coursesCompleted'];

    $stmt = $pdo->prepare('
        SELECT
            a.id, a.code, a.title, a.description, a.icon, a.category,
            a.xp_reward, a.rarity, a.target_metric, a.threshold, a.created_at,
            ua.unlocked_at,
            (ua.id IS NOT NULL) AS unlocked
        FROM achievements a
        LEFT JOIN user_achievements ua ON a.id = ua.achievement_id AND ua.user_id = :user_id
        ORDER BY unlocked DESC, a.category ASC, a.threshold ASC
    ');
    $stmt->execute(['user_id' => $authUserId]);
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

    $achievements = [];
    $unlockedCount = 0;
    $totalXpEarned = 0;
    foreach ($rows as $row) {
        $unlocked = (bool)$row['unlocked'];
        $xp = (int)($row['xp_reward'] ?? 0);
        $metric = $row['target_metric'] ?? '';
        $threshold = (int)($row['threshold'] ?? 1);
        $currentVal = ($metric && isset($stats[$metric])) ? (int)$stats[$metric] : 0;

        if ($unlocked) {
            $unlockedCount++;
            $totalXpEarned += $xp;
            $progress = $threshold;
        } else {
            $progress = min($currentVal, $threshold);
        }

        $achievements[] = [
            'id' => $row['id'],
            'code' => $row['code'],
            'title' => $row['title'],
            'description' => $row['description'],
            'icon' => $row['icon'],
            'badge' => $row['icon'],
            'category' => $row['category'],
            'xp' => $xp,
            'xp_reward' => $xp,
            'rarity' => $row['rarity'],
            'target_metric' => $metric,
            'threshold' => $threshold,
            'progress' => $progress,
            'unlocked' => $unlocked,
            'is_completed' => $unlocked,
            'unlocked_at' => $row['unlocked_at'],
            'created_at' => $row['created_at'],
        ];
    }

    echo json_encode([
        'success' => true,
        'achievements' => $achievements,
        'total' => count($achievements),
        'unlocked_count' => $unlockedCount,
        'total_xp_earned' => $totalXpEarned,
        'user_stats' => $userStats,
    ]);
} catch (Exception $e) {
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
