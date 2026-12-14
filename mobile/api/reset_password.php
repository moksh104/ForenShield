<?php
/**
 * ForenShield — Reset Password Endpoint
 *
 * Validates email + verified one-time resetToken from verify_otp.php,
 * updates users.password_hash using password_hash(), and revokes all refresh tokens.
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rate_limiter.php';

$payload = json_decode(file_get_contents('php://input'), true);
$email = strtolower(trim((string)($payload['email'] ?? '')));
$resetToken = trim((string)($payload['reset_token'] ?? $payload['resetToken'] ?? ''));
$newPassword = (string)($payload['new_password'] ?? $payload['password'] ?? '');

if ($email === '' || $resetToken === '' || $newPassword === '') {
    http_response_code(400);
    echo json_encode(['error' => 'Email, reset_token, and new_password are required.']);
    exit;
}

if (strlen($newPassword) < 8) {
    http_response_code(400);
    echo json_encode(['error' => 'New password must be at least 8 characters.']);
    exit;
}

enforceRateLimit('reset_password', $email, 5, 900);

try {
    $db = getDb();

    $stmt = $db->prepare("
        SELECT o.id AS otp_id, o.user_id, o.verified_token_hash, o.verified_expires_at
        FROM otp_codes o
        INNER JOIN users u ON u.id = o.user_id
        WHERE LOWER(u.email) = LOWER(:email)
          AND o.verified_token_hash IS NOT NULL
        ORDER BY o.id DESC
        LIMIT 1
    ");
    $stmt->execute(['email' => $email]);
    $record = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$record || empty($record['verified_expires_at']) || strtotime((string)$record['verified_expires_at']) < time()) {
        http_response_code(401);
        echo json_encode(['error' => 'Reset session expired or invalid. Please request a new code.']);
        exit;
    }

    $providedHash = hashRefreshToken($resetToken);
    if (!hash_equals((string)$record['verified_token_hash'], $providedHash)) {
        http_response_code(401);
        echo json_encode(['error' => 'Invalid reset token.']);
        exit;
    }

    $passwordHash = password_hash($newPassword, PASSWORD_DEFAULT);
    $uid = (int)$record['user_id'];

    $db->beginTransaction();

    $db->prepare('UPDATE users SET password_hash = :hash, updated_at = NOW() WHERE id = :uid')
        ->execute(['hash' => $passwordHash, 'uid' => $uid]);

    // Revoke ALL refresh tokens so old sessions cannot refresh after password reset
    $db->prepare('DELETE FROM refresh_tokens WHERE user_id = :uid')
        ->execute(['uid' => $uid]);

    // Remove used OTP & reset token
    $db->prepare('DELETE FROM otp_codes WHERE user_id = :uid')
        ->execute(['uid' => $uid]);

    $db->commit();

    echo json_encode([
        'success' => true,
        'message' => 'Password updated successfully. Please sign in with your new password.',
    ]);
} catch (Exception $e) {
    if (isset($db) && $db->inTransaction()) {
        $db->rollBack();
    }
    error_log('[reset_password] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Unable to update password right now.']);
}
