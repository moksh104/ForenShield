<?php
/**
 * ForenShield — SMTP Mailer Helper (PHPMailer)
 *
 * Uses environment variables loaded from mobile/api/.env (or process env).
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
 * Send a 6-digit password-reset OTP email via PHPMailer SMTP.
 * Returns true if delivered, false if SMTP is unconfigured or sending failed.
 */
function sendOtpEmail(string $toEmail, string $recipientName, string $otpCode): bool
{
    $mail = createConfiguredMailer();
    if ($mail === null) {
        error_log('[mailer] SMTP credentials not configured; skipped live OTP delivery.');
        return false;
    }

    try {
        $safeName = htmlspecialchars($recipientName !== '' ? $recipientName : 'Analyst', ENT_QUOTES, 'UTF-8');
        $safeOtp = htmlspecialchars($otpCode, ENT_QUOTES, 'UTF-8');

        $mail->addAddress($toEmail, $recipientName !== '' ? $recipientName : $toEmail);
        $mail->isHTML(true);
        $mail->Subject = 'ForenShield Password Reset Verification Code';
        $mail->Body = "<p>Hello {$safeName},</p>"
            . "<p>Use this 6-digit verification code to reset your ForenShield password:</p>"
            . "<p style=\"font-size:24px;font-weight:bold;letter-spacing:4px;\">{$safeOtp}</p>"
            . "<p>This code expires in <strong>10 minutes</strong> and allows up to 5 attempts. "
            . "If you did not request this, you can safely ignore this email.</p>";
        $mail->AltBody = "Your ForenShield verification code is: {$otpCode}\n"
            . "It expires in 10 minutes (max 5 attempts).";

        return $mail->send();
    } catch (MailerException $e) {
        error_log('[mailer] SMTP send error: ' . $e->getMessage());
        return false;
    } catch (Throwable $e) {
        error_log('[mailer] Unexpected mail error: ' . $e->getMessage());
        return false;
    }
}
