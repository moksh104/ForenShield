<?php
/**
 * ForenShield — Centralized JWT Authentication Middleware
 *
 * Validates Bearer JWT, casts sub to int, verifies the user still exists,
 * and rejects tokens issued before users.password_changed_at.
 */

require_once __DIR__ . '/config.php';

use Firebase\JWT\JWT;
use Firebase\JWT\Key;

function _extractBearerToken(): ?string
{
    $authorization = '';
    if (function_exists('getallheaders')) {
        $headers = getallheaders();
        if (isset($headers['Authorization'])) {
            $authorization = (string)$headers['Authorization'];
        } elseif (isset($headers['authorization'])) {
            $authorization = (string)$headers['authorization'];
        }
    }
    if ($authorization === '' && isset($_SERVER['HTTP_AUTHORIZATION'])) {
        $authorization = (string)$_SERVER['HTTP_AUTHORIZATION'];
    }
    if ($authorization === '' && isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) {
        $authorization = (string)$_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
    }
    if ($authorization !== '' && preg_match('/Bearer\s+(\S+)/i', $authorization, $matches)) {
        return $matches[1];
    }
    return null;
}

function _validateJwtAndUser(string $token, ?PDO $db = null, ?object &$decodedOut = null): ?int
{
    try {
        $decoded = JWT::decode($token, new Key(JWT_SECRET, 'HS256'));
    } catch (Throwable $e) {
        return null;
    }

    $userId = (int)($decoded->sub ?? 0);
    if ($userId <= 0) {
        return null;
    }

    $pdo = $db ?? getDb();
    $stmt = $pdo->prepare('SELECT EXTRACT(EPOCH FROM password_changed_at) AS pwd_changed_epoch FROM users WHERE id = :uid LIMIT 1');
    $stmt->execute(['uid' => $userId]);
    $row = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$row) {
        return null;
    }

    if ($row['pwd_changed_epoch'] !== null) {
        $iat = isset($decoded->iat) ? (float)$decoded->iat : 0.0;
        if ($iat < (float)$row['pwd_changed_epoch']) {
            return null;
        }
    }

    $decodedOut = $decoded;
    return $userId;
}

/**
 * Requires a valid, non-revoked JWT Bearer token and returns the authenticated user ID.
 * Responds with HTTP 401 and terminates execution otherwise.
 */
function requireAuth(?PDO $db = null, ?object &$decodedOut = null): int
{
    $token = _extractBearerToken();
    if ($token === null) {
        http_response_code(401);
        echo json_encode(['error' => 'Missing or invalid Authorization header.']);
        exit;
    }

    $userId = _validateJwtAndUser($token, $db, $decodedOut);
    if ($userId === null) {
        http_response_code(401);
        echo json_encode(['error' => 'Invalid or expired token.']);
        exit;
    }

    return $userId;
}

/**
 * Validates JWT if an Authorization Bearer header is present; returns null when omitted.
 * Still responds 401 if an invalid or pre-password-reset token is provided.
 */
function optionalAuth(?PDO $db = null, ?object &$decodedOut = null): ?int
{
    $token = _extractBearerToken();
    if ($token === null) {
        return null;
    }

    $userId = _validateJwtAndUser($token, $db, $decodedOut);
    if ($userId === null) {
        http_response_code(401);
        echo json_encode(['error' => 'Invalid or expired token.']);
        exit;
    }

    return $userId;
}
