<?php
/**
 * ForenShield — Forgot Password (OTP Generation + SMTP Dispatch)
 *
 * Security guarantees:
 * - Rate limited (5 attempts / 15 min per IP + email)
 * - 6-digit OTP via CSPRNG random_int()
 * - Stores ONLY keyed SHA-256 hash in otp_codes.otp_code (never plaintext)
 * - 10-minute expiry & max 5 verification attempts
 * - Identical HTTP 200 response whether or not the email exists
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

$genericResponse = [
    'success' => true,
    'message' => 'If an account matches that email address, a 6-digit verification code has been sent.',
];

try {
    $db = getDb();
    $stmt = $db->prepare('SELECT id, full_name FROM users WHERE LOWER(email) = LOWER(:email) LIMIT 1');
    $stmt->execute(['email' => $email]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    if ($user) {
        $otpCode = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $otpHash = hash_hmac('sha256', $otpCode . '|' . (int)$user['id'], JWT_SECRET);

        // Replace any prior OTP codes for this user so only the latest code is valid
        $db->prepare('DELETE FROM otp_codes WHERE user_id = :user_id')
            ->execute(['user_id' => (int)$user['id']]);

        $ins = $db->prepare("
            INSERT INTO otp_codes (user_id, otp_code, expires_at, attempts)
            VALUES (:user_id, :otp_hash, NOW() + INTERVAL '10 minutes', 0)
        ");
        $ins->execute([
            'user_id' => (int)$user['id'],
            'otp_hash' => $otpHash,
        ]);

        sendOtpEmail($email, (string)($user['full_name'] ?? 'Analyst'), $otpCode);
    }

    echo json_encode($genericResponse);
} catch (Exception $e) {
    error_log('[forgot_password] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Unable to process password reset request right now.']);
}
