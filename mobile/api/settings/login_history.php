<?php
require_once __DIR__ . '/../cors.php';
require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../require_auth.php';

$userId = requireAuth();

$page = isset($_GET['page']) ? (int)$_GET['page'] : 1;
if ($page < 1) $page = 1;
$limit = 20;
$offset = ($page - 1) * $limit;

$db = getDb();
$stmt = $db->prepare('SELECT id, device_name, platform, ip_address, login_time, logout_time, status FROM login_history WHERE user_id = :user_id ORDER BY login_time DESC LIMIT :limit OFFSET :offset');
$stmt->bindValue(':user_id', $userId, PDO::PARAM_INT);
$stmt->bindValue(':limit', $limit, PDO::PARAM_INT);
$stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
$stmt->execute();
$history = $stmt->fetchAll(PDO::FETCH_ASSOC);

echo json_encode([
    'page' => $page,
    'history' => $history,
    'has_more' => count($history) === $limit
]);
