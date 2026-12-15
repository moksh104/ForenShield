<?php
require_once __DIR__ . '/../cors.php';
require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../require_auth.php';

$userId = requireAuth();

$db = getDb();
$stmt = $db->prepare('SELECT id, device_name, platform, app_version, ip_address, login_at, last_active, is_current, fcm_token FROM device_sessions WHERE user_id = :user_id ORDER BY last_active DESC');
$stmt->execute(['user_id' => $userId]);
$devices = $stmt->fetchAll(PDO::FETCH_ASSOC);

echo json_encode(['devices' => $devices]);
