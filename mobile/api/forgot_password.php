<?php
/**
 * ForenShield — Forgot Password (OTP Generation + SMTP Dispatch)
 *
 * Security guarantees:
 * - Rate limited by both IP+email and email-alone (5 attempts / 15 min)
 * - Sends identical HTTP 200 JSON response + closes client stream BEFORE DB lookup / OTP / SMTP
 *   so response timing and status never leak email existence or SMTP failures
 * - Enforces a 60-second per-user cooldown via otp_codes.created_at
 * - 6-digit OTP via CSPRNG random_int(), stored ONLY as OTP_PEPPER keyed HMAC-SHA256
 * - All mail errors caught and logged silently
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rate_limiter.php';
require_once __DIR__ . '/lib/mailer.php';

$payload = json_decode(file_get_contents('php://input'), true);
$email = strtolower(trim((string)($payload['email'] ?? '')));

if ($email === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    http_response_code(400);
    echo json_encode(['error' => 'A valid email address is required.']);
    exit;
}

enforceRateLimit('forgot_password', $email, 5, 900);
enforceEmailRateLimit('forgot_password_email', $email, 5, 900);

$genericResponse = [
    'success' => true,
    'message' => 'If an account matches that email address, a 6-digit verification code has been sent.',
];
$body = json_encode($genericResponse);

// Flush response immediately so DB lookup and SMTP latency/errors cannot leak email existence.
ignore_user_abort(true);
while (ob_get_level() > 0) {
    @ob_end_clean();
}
header('Content-Type: application/json; charset=UTF-8');
header('Connection: close');
header('Content-Length: ' . strlen($body));
echo $body;

if (function_exists('fastcgi_finish_request')) {
    fastcgi_finish_request();
} else {
    @flush();
}

try {
    $db = getDb();
    $stmt = $db->prepare('SELECT id, full_name FROM users WHERE LOWER(email) = LOWER(:email) LIMIT 1');
    $stmt->execute(['email' => $email]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    if ($user) {
        $uid = (int)$user['id'];

        // 60-second per-user resend cooldown so rapid requests cannot reset the 5-attempt OTP budget
        $cooldownStmt = $db->prepare("
            SELECT 1 FROM otp_codes
            WHERE user_id = :user_id
              AND created_at > NOW() - INTERVAL '60 seconds'
            ORDER BY id DESC
            LIMIT 1
        ");
        $cooldownStmt->execute(['user_id' => $uid]);
        if ($cooldownStmt->fetchColumn()) {
            return;
        }

        $otpCode = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $otpHash = hash_hmac('sha256', $otpCode . '|' . $uid, OTP_PEPPER);

        // Replace any prior OTP codes for this user so only the latest code is valid
        $db->prepare('DELETE FROM otp_codes WHERE user_id = :user_id')
            ->execute(['user_id' => $uid]);

        $ins = $db->prepare("
            INSERT INTO otp_codes (user_id, otp_code, expires_at, attempts, created_at)
            VALUES (:user_id, :otp_hash, NOW() + INTERVAL '10 minutes', 0, NOW())
        ");
        $ins->execute([
            'user_id' => $uid,
            'otp_hash' => $otpHash,
        ]);

        try {
            sendOtpEmail($email, (string)($user['full_name'] ?? 'Analyst'), $otpCode);
        } catch (Throwable $mailErr) {
            error_log('[forgot_password] Mail dispatch failed: ' . $mailErr->getMessage());
        }
    }
} catch (Throwable $e) {
    error_log('[forgot_password] Background processing error: ' . $e->getMessage());
}
