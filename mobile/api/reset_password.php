<?php
/**
 * ForenShield — Reset Password Endpoint
 *
 * Validates email + verified one-time resetToken inside a FOR UPDATE transaction,
 * updates users.password_hash + users.password_changed_at, and revokes all refresh tokens.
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

if (strlen($newPassword) < 8 || strlen($newPassword) > 72) {
    http_response_code(400);
    echo json_encode(['error' => 'New password must be between 8 and 72 bytes.']);
    exit;
}

enforceRateLimit('reset_password', $email, 5, 900);
enforceEmailRateLimit('reset_password_email', $email, 5, 900);

try {
    $db = getDb();
    $db->beginTransaction();

    $stmt = $db->prepare("
        SELECT o.id AS otp_id, o.user_id, o.verified_token_hash
        FROM otp_codes o
        INNER JOIN users u ON u.id = o.user_id
        WHERE LOWER(u.email) = LOWER(:email)
          AND o.verified_token_hash IS NOT NULL
          AND o.verified_expires_at > NOW()
        ORDER BY o.id DESC
        LIMIT 1
        FOR UPDATE OF o
    ");
    $stmt->execute(['email' => $email]);
    $record = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$record) {
        $db->rollBack();
        http_response_code(401);
        echo json_encode(['error' => 'Reset session expired or invalid. Please request a new code.']);
        exit;
    }

    $providedHash = hashRefreshToken($resetToken);
    if (!hash_equals((string)$record['verified_token_hash'], $providedHash)) {
        $db->rollBack();
        http_response_code(401);
        echo json_encode(['error' => 'Reset session expired or invalid. Please request a new code.']);
        exit;
    }

    $passwordHash = password_hash($newPassword, PASSWORD_DEFAULT);
    $uid = (int)$record['user_id'];
    $changedAt = microtime(true);

    $db->prepare('UPDATE users SET password_hash = :hash, updated_at = NOW(), password_changed_at = TO_TIMESTAMP(:changed_at) WHERE id = :uid')
        ->execute(['hash' => $passwordHash, 'changed_at' => $changedAt, 'uid' => $uid]);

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
} catch (Throwable $e) {
    if (isset($db) && $db->inTransaction()) {
        $db->rollBack();
    }
    error_log('[reset_password] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Unable to update password right now.']);
}
