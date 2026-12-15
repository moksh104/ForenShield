<?php
/**
 * ForenShield — Achievements Check API
 *
 * GET /achievements/check.php
 * Force-triggers achievement evaluation for the authenticated user.
 */
require_once __DIR__ . '/../cors.php';
require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../require_auth.php';
require_once __DIR__ . '/../achievement_engine.php';

$authUserId = requireAuth();

$pdo = getDb();
try {
    $pdo->beginTransaction();
    $updStmt = $pdo->prepare("SELECT * FROM leaderboard_stats WHERE user_id = :uid");
    $updStmt->execute(['uid' => $authUserId]);
    $stats = $updStmt->fetch(PDO::FETCH_ASSOC);

    $newAchievements = evaluateAchievements($pdo, $authUserId, $stats);
    $pdo->commit();

    echo json_encode(['success' => true, 'unlocked' => array_column($newAchievements, 'title')]);
} catch (Exception $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
