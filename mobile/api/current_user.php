<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rank_service.php';
require_once __DIR__ . '/lib/user_stats.php';

use Firebase\JWT\JWT;
use Firebase\JWT\Key;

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

$token = $matches[1];

try {
    $decoded = JWT::decode($token, new Key(JWT_SECRET, 'HS256'));
} catch (Exception $e) {
    http_response_code(401);
    echo json_encode(['error' => 'Invalid or expired token.']);
    exit;
}

$userId = $decoded->sub ?? null;
if (!$userId) {
    http_response_code(401);
    echo json_encode(['error' => 'Invalid token payload.']);
    exit;
}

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
