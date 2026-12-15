<?php
require_once __DIR__ . '/../cors.php';
require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../require_auth.php';

$userId = requireAuth();

$payload = json_decode(file_get_contents('php://input'), true);
$sessionId = $payload['session_id'] ?? null;

if (!$sessionId) {
    http_response_code(400);
    echo json_encode(['error' => 'Session ID is required']);
    exit;
}

$db = getDb();
$stmt = $db->prepare('DELETE FROM device_sessions WHERE id = ? AND user_id = ?');
$stmt->execute([$sessionId, $userId]);

echo json_encode(['success' => true]);
