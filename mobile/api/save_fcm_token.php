<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';

header('Content-Type: application/json');

$authUserId = requireAuth();

// Parse Input
$payload = json_decode(file_get_contents('php://input'), true);
$userId = $authUserId;
$fcmToken = trim($payload['fcm_token'] ?? '');

if (!$fcmToken) {
    http_response_code(400);
    echo json_encode(['error' => 'FCM token is required.']);
    exit;
}

try {
    $db = getDb();
    $stmt = $db->prepare('UPDATE users SET fcm_token = :fcm_token WHERE id = :id');
    $stmt->execute([
        'fcm_token' => $fcmToken,
        'id' => $userId,
    ]);

    echo json_encode([
        'success' => true,
        'message' => 'FCM token saved successfully.',
        'user_id' => $userId,
    ]);
} catch (Exception $e) {
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
