<?php
/**
 * ForenShield — Verify OTP Code
 *
 * Security guarantees:
 * - Validates 6-digit numeric format before DB access
 * - Rate limited by IP+email and email-alone (5 attempts / 15 min)
 * - Claims OTP attempt atomically in PostgreSQL (attempts < 5 AND expires_at > NOW() AND otp_code <> 'USED')
 * - Verifies keyed HMAC-SHA256 OTP hash (OTP_PEPPER) with hash_equals()
 * - Returns ONLY {success, resetToken}; never mints session JWTs or refresh tokens
 * - Uniform generic error message on every verification failure
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rate_limiter.php';

$payload = json_decode(file_get_contents('php://input'), true);
$email = strtolower(trim((string)($payload['email'] ?? '')));
$otpCode = trim((string)($payload['otp_code'] ?? ''));

if ($email === '' || !filter_var($email, FILTER_VALIDATE_EMAIL) || !preg_match('/^\d{6}$/', $otpCode)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid or expired verification code.']);
    exit;
}

enforceRateLimit('verify_otp', $email, 5, 900);
enforceEmailRateLimit('verify_otp_email', $email, 5, 900);

try {
    $db = getDb();

    // Atomically claim one attempt before comparing hashes to prevent parallel brute-force races
    $claim = $db->prepare("
        UPDATE otp_codes SET attempts = attempts + 1
        WHERE id = (
            SELECT o.id
            FROM otp_codes o
            INNER JOIN users u ON u.id = o.user_id
            WHERE LOWER(u.email) = LOWER(:email)
            ORDER BY o.id DESC
            LIMIT 1
        )
          AND attempts < 5
          AND expires_at > NOW()
          AND otp_code <> 'USED'
        RETURNING id, user_id, otp_code
    ");
    $claim->execute(['email' => $email]);
    $rec = $claim->fetch(PDO::FETCH_ASSOC);

    if (
        !$rec
        || !hash_equals(
            (string)$rec['otp_code'],
            hash_hmac('sha256', $otpCode . '|' . (int)$rec['user_id'], OTP_PEPPER)
        )
    ) {
        http_response_code(401);
        echo json_encode(['error' => 'Invalid or expired verification code.']);
        exit;
    }

    // Consume OTP and issue a short-lived one-time password-reset token (hashed in DB)
    $resetToken = bin2hex(random_bytes(32));
    $resetTokenHash = hashRefreshToken($resetToken);

    $db->prepare("
        UPDATE otp_codes
        SET otp_code = 'USED',
            verified_token_hash = :rhash,
            verified_expires_at = NOW() + INTERVAL '15 minutes'
        WHERE id = :id
    ")->execute([
        'rhash' => $resetTokenHash,
        'id' => (int)$rec['id'],
    ]);

    echo json_encode([
        'success' => true,
        'resetToken' => $resetToken,
    ]);
} catch (Throwable $e) {
    error_log('[verify_otp] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Unable to verify code right now.']);
}
