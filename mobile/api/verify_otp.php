<?php
/**
 * ForenShield — Verify OTP Code
 *
 * Security guarantees:
 * - Rate limited (5 attempts / 15 min per IP + email)
 * - Verifies keyed SHA-256 OTP hash with hash_equals()
 * - Tracks failed attempts per code (max 5 attempts) and invalidates once exceeded
 * - Enforces 10-minute expiry
 * - Issues a short-lived one-time reset_token (stored hashed) alongside session tokens
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rate_limiter.php';

use Firebase\JWT\JWT;

$payload = json_decode(file_get_contents('php://input'), true);
$email = strtolower(trim((string)($payload['email'] ?? '')));
$otpCode = trim((string)($payload['otp_code'] ?? ''));

if ($email === '' || $otpCode === '') {
    http_response_code(400);
    echo json_encode(['error' => 'Email and 6-digit verification code are required.']);
    exit;
}

enforceRateLimit('verify_otp', $email, 5, 900);

try {
    $db = getDb();

    $stmt = $db->prepare("
        SELECT o.id, o.user_id, o.otp_code, o.expires_at, COALESCE(o.attempts, 0) AS attempts,
               u.email, u.full_name
        FROM otp_codes o
        INNER JOIN users u ON u.id = o.user_id
        WHERE LOWER(u.email) = LOWER(:email)
        ORDER BY o.id DESC
        LIMIT 1
    ");
    $stmt->execute(['email' => $email]);
    $record = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$record) {
        http_response_code(401);
        echo json_encode(['error' => 'Invalid or expired verification code.']);
        exit;
    }

    if ((int)$record['attempts'] >= 5) {
        http_response_code(429);
        echo json_encode(['error' => 'Maximum verification attempts exceeded. Please request a new code.']);
        exit;
    }

    if (strtotime((string)$record['expires_at']) < time() || $record['otp_code'] === 'USED') {
        http_response_code(401);
        echo json_encode(['error' => 'Verification code has expired. Please request a new one.']);
        exit;
    }

    $expectedHash = hash_hmac('sha256', $otpCode . '|' . (int)$record['user_id'], JWT_SECRET);
    if (!hash_equals((string)$record['otp_code'], $expectedHash)) {
        $newAttempts = (int)$record['attempts'] + 1;
        if ($newAttempts >= 5) {
            $db->prepare('UPDATE otp_codes SET attempts = :att, expires_at = NOW() WHERE id = :id')
                ->execute(['att' => $newAttempts, 'id' => (int)$record['id']]);
            http_response_code(429);
            echo json_encode(['error' => 'Maximum verification attempts exceeded. Please request a new code.']);
            exit;
        }

        $db->prepare('UPDATE otp_codes SET attempts = :att WHERE id = :id')
            ->execute(['att' => $newAttempts, 'id' => (int)$record['id']]);
        http_response_code(401);
        echo json_encode(['error' => 'Invalid verification code.']);
        exit;
    }

    // Consume OTP and issue a short-lived one-time password-reset token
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
        'id' => (int)$record['id'],
    ]);

    $accessToken = JWT::encode(
        [
            'sub' => (int)$record['user_id'],
            'email' => $record['email'],
            'name' => $record['full_name'],
            'iat' => time(),
            'exp' => time() + 3600,
        ],
        JWT_SECRET,
        'HS256'
    );

    $refreshToken = bin2hex(random_bytes(32));
    $refreshTokenHash = hashRefreshToken($refreshToken);

    $db->prepare('INSERT INTO refresh_tokens (user_id, refresh_token, created_at) VALUES (:user_id, :refresh_token, NOW())')
        ->execute([
            ':user_id' => (int)$record['user_id'],
            ':refresh_token' => $refreshTokenHash,
        ]);

    echo json_encode([
        'success' => true,
        'resetToken' => $resetToken,
        'accessToken' => $accessToken,
        'refreshToken' => $refreshToken,
        'user' => [
            'id' => (string)$record['user_id'],
            'email' => $record['email'],
            'displayName' => $record['full_name'],
        ],
    ]);
} catch (Exception $e) {
    error_log('[verify_otp] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Unable to verify code right now.']);
}
