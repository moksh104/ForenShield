<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';

$userId = requireAuth();

$data = json_decode(file_get_contents('php://input'), true);

$fullName = $data['full_name'] ?? null;
$email = $data['email'] ?? null;
$phone = $data['phone'] ?? null;
$avatarUrl = $data['avatar_url'] ?? null;

$db = getDb();
$updates = [];
$params = ['id' => $userId];

if ($fullName !== null) {
    $updates[] = 'full_name = :full_name';
    $params['full_name'] = $fullName;
}
if ($email !== null) {
    $updates[] = 'email = :email';
    $params['email'] = $email;
}
if ($phone !== null) {
    $updates[] = 'phone = :phone';
    $params['phone'] = $phone;
}
if ($avatarUrl !== null) {
    $updates[] = 'avatar_url = :avatar_url';
    $params['avatar_url'] = $avatarUrl;
}

if (!empty($updates)) {
    $sql = 'UPDATE users SET ' . implode(', ', $updates) . ', updated_at = CURRENT_TIMESTAMP WHERE id = :id';
    $stmt = $db->prepare($sql);
    $stmt->execute($params);
}

// Return updated profile
$stmt = $db->prepare('SELECT id, full_name, email, phone, avatar_url, created_at FROM users WHERE id = :id');
$stmt->execute(['id' => $userId]);
$user = $stmt->fetch(PDO::FETCH_ASSOC);

$response = [
    'id' => (string)$user['id'],
    'full_name' => $user['full_name'],
    'email' => $user['email'],
    'phone' => $user['phone'] ?? '',
    'role' => 'Forensic Specialist',
    'avatar_url' => $user['avatar_url'] ?? '',
    'xp_points' => 1450,
    'rank_title' => 'Analyst II',
    'member_since' => date('M Y', strtotime($user['created_at'])),
    'account_status' => 'Active / Verified',
    'level' => 5,
    'next_level_xp' => 2000
];

echo json_encode($response);
