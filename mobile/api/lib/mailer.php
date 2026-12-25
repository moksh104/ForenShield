<?php
/**
 * ForenShield — Email Delivery Helper (Brevo HTTPS API + PHPMailer SMTP Fallback)
 *
 * Uses Brevo HTTP API v3 over port 443 when BREVO_API_KEY & MAIL_FROM_EMAIL
 * are configured (required on Render free tier where outbound SMTP is blocked).
 * Falls back to PHPMailer SMTP only if Brevo is unconfigured and SMTP_* env vars exist.
 */

use PHPMailer\PHPMailer\PHPMailer;
use PHPMailer\PHPMailer\Exception as MailerException;

require_once __DIR__ . '/../vendor/autoload.php';

function createConfiguredMailer(): ?PHPMailer
{
    $host = trim((string)(getenv('SMTP_HOST') ?: ''));
    $user = trim((string)(getenv('SMTP_USER') ?: ''));
    $pass = (string)(getenv('SMTP_PASS') ?: '');
    $port = (int)(getenv('SMTP_PORT') ?: 587);
    $encryption = strtolower(trim((string)(getenv('SMTP_ENCRYPTION') ?: 'tls')));
    $fromEmail = trim((string)(getenv('SMTP_FROM_EMAIL') ?: $user));
    $fromName = trim((string)(getenv('SMTP_FROM_NAME') ?: 'ForenShield Security'));

    if ($host === '' || $user === '' || $pass === '' || $fromEmail === '') {
        return null;
    }

    $mail = new PHPMailer(true);
    $mail->isSMTP();
    $mail->Host = $host;
    $mail->SMTPAuth = true;
    $mail->Username = $user;
    $mail->Password = $pass;
    $mail->Port = $port > 0 ? $port : 587;
    $mail->SMTPSecure = $encryption === 'ssl'
        ? PHPMailer::ENCRYPTION_SMTPS
        : PHPMailer::ENCRYPTION_STARTTLS;
    $mail->Timeout = 10;
    $mail->CharSet = 'UTF-8';
    $mail->setFrom($fromEmail, $fromName);

    return $mail;
}

/**
 * Send a 6-digit password-reset OTP email via Brevo HTTPS API (preferred)
 * or PHPMailer SMTP fallback when running outside SMTP-blocked hosts.
 */
function sendOtpEmail(string $toEmail, string $recipientName, string $otpCode): bool
{
    $name = trim($recipientName) !== '' ? trim($recipientName) : 'Analyst';
    $safeName = htmlspecialchars($name, ENT_QUOTES, 'UTF-8');
    $safeOtp = htmlspecialchars($otpCode, ENT_QUOTES, 'UTF-8');

    $htmlBody = "<p>Hello {$safeName},</p>"
        . "<p>Your verification code:</p>"
        . "<p style=\"font-size:24px;font-weight:bold;letter-spacing:4px;\">{$safeOtp}</p>"
        . "<p>This code expires in <strong>10 minutes</strong> and allows up to 5 attempts. "
        . "If you did not request this, ignore this email.</p>";
    $textBody = "Your ForenShield verification code is: {$otpCode}\n"
        . "It expires in 10 minutes (max 5 attempts).";

    // 1. Primary: Brevo Transactional Email HTTP API (port 443, works on Render free tier)
    $brevoApiKey = trim((string)(getenv('BREVO_API_KEY') ?: ''), " \t\n\r\0\x0B\"'");
    $fromEmail = trim((string)(getenv('MAIL_FROM_EMAIL') ?: getenv('SMTP_FROM_EMAIL') ?: ''), " \t\n\r\0\x0B<>\"'");
    $fromName = trim((string)(getenv('MAIL_FROM_NAME') ?: getenv('SMTP_FROM_NAME') ?: 'ForenShield Security'), " \t\n\r\0\x0B\"'");

    if ($brevoApiKey !== '' && $fromEmail !== '') {
        $payload = [
            'sender' => ['name' => $fromName, 'email' => $fromEmail],
            'to' => [['email' => $toEmail, 'name' => $name]],
            'subject' => 'ForenShield Password Reset Verification Code',
            'htmlContent' => $htmlBody,
            'textContent' => $textBody,
        ];

        $ch = curl_init('https://api.brevo.com/v3/smtp/email');
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_HTTPHEADER => [
                'accept: application/json',
                'content-type: application/json',
                'api-key: ' . $brevoApiKey,
            ],
            CURLOPT_POSTFIELDS => json_encode($payload),
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_CONNECTTIMEOUT => 5,
            CURLOPT_TIMEOUT => 10,
        ]);
        $respBody = (string)curl_exec($ch);
        $code = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
        $curlErr = curl_error($ch);
        curl_close($ch);

        if ($code >= 200 && $code < 300) {
            return true;
        }
        $snippet = trim(substr(preg_replace('/\s+/', ' ', $respBody), 0, 240));
        error_log("[mailer] Brevo HTTP $code" . ($curlErr !== '' ? " ($curlErr)" : '') . ($snippet !== '' ? " body=$snippet" : ''));
        return false;
    }

    // 2. Local fallback: PHPMailer SMTP (disabled when SMTP_* env vars are absent)
    $mail = createConfiguredMailer();
    if ($mail === null) {
        error_log('[mailer] BREVO_API_KEY / MAIL_FROM_EMAIL (and SMTP fallback) not configured; skipped live OTP delivery.');
        return false;
    }

    try {
        $mail->addAddress($toEmail, $name);
        $mail->isHTML(true);
        $mail->Subject = 'ForenShield Password Reset Verification Code';
        $mail->Body = $htmlBody;
        $mail->AltBody = $textBody;

        return $mail->send();
    } catch (MailerException $e) {
        error_log('[mailer] SMTP send error: ' . $e->getMessage());
        return false;
    } catch (Throwable $e) {
        error_log('[mailer] Unexpected mail error: ' . $e->getMessage());
        return false;
    }
}
