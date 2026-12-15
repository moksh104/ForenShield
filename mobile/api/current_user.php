<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';
require_once __DIR__ . '/rank_service.php';
require_once __DIR__ . '/lib/user_stats.php';

$userId = requireAuth();

$db = getDb();
$stmt = $db->prepare('
    SELECT
        u.id,
        u.full_name,
        u.email,
        u.avatar_url,
        u.created_at,
        COALESCE(ls.total_xp, 0) AS total_xp,
        COALESCE(ls.current_streak, 0) AS current_streak
    FROM users u
    LEFT JOIN leaderboard_stats ls ON ls.user_id = u.id
    WHERE u.id = :id
');
$stmt->execute(['id' => $userId]);
$user = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$user) {
    http_response_code(404);
    echo json_encode(['error' => 'User not found.']);
    exit;
}

$stats = getUserStats($db, (int)$userId);

$response = [
    'id' => (string)$user['id'],
    'email' => $user['email'],
    'displayName' => $stats['name'],
    'avatarUrl' => $stats['avatarUrl'],
    'totalXp' => $stats['totalXp'],
    'level' => $stats['level'],
    'rank' => $stats['rank'],
    'xpToNextLevel' => $stats['xpToNextLevel'],
    'nextRank' => $stats['nextRank'],
    'currentStreak' => $stats['streak'],
    'user_stats' => $stats,
    'createdAt' => date(DATE_ATOM, strtotime($user['created_at'])),
];

echo json_encode($response);
