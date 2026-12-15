<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';

header('Content-Type: application/json');

$authUserId = requireAuth();

$db = getDb();
$input = json_decode(file_get_contents('php://input'), true);
$notificationId = (int)($input['notification_id'] ?? $_GET['id'] ?? 0);
$markAll = !empty($input['mark_all']);

try {
    if ($markAll) {
        $stmt = $db->prepare('UPDATE notifications SET is_read = TRUE WHERE user_id = :user_id');
        $stmt->execute(['user_id' => $authUserId]);
    } elseif ($notificationId > 0) {
        $stmt = $db->prepare('UPDATE notifications SET is_read = TRUE WHERE id = :id AND user_id = :user_id');
        $stmt->execute(['id' => $notificationId, 'user_id' => $authUserId]);
    } else {
        http_response_code(400);
        echo json_encode(['error' => 'Valid notification_id or mark_all flag required.']);
        exit;
    }

    echo json_encode([
        'success' => true,
        'message' => 'Notification(s) marked as read.',
    ]);
} catch (Exception $e) {
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
