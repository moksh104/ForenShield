<?php

/**
 * ForenShield Auth Security Helpers (Rate Limiting & Refresh Token Hashing)
 */

/**
 * Computes deterministic SHA-256 hash for refresh/session tokens stored in DB.
 */
function hashRefreshToken(string $token): string
{
    return hash('sha256', $token);
}

/**
 * Internal locked fixed-window rate limiter by opaque bucket key.
 */
function _enforceRateLimitBucket(string $action, string $bucketMaterial, int $maxAttempts, int $windowSeconds): void
{
    $bucketKey = hash('sha256', $bucketMaterial);
    $bucketFile = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'forenshield_rl_' . $bucketKey . '.json';

    $fh = @fopen($bucketFile, 'c+');
    if ($fh === false) {
        error_log("[rate_limiter] Unable to open bucket file for $action");
        return;
    }

    try {
        if (!flock($fh, LOCK_EX)) {
            return;
        }

        $now = time();
        $raw = stream_get_contents($fh);
        $data = $raw ? json_decode($raw, true) : null;
        $attempts = [];
        if (is_array($data) && isset($data['attempts']) && is_array($data['attempts'])) {
            foreach ($data['attempts'] as $ts) {
                $tsInt = (int)$ts;
                if (($now - $tsInt) < $windowSeconds) {
                    $attempts[] = $tsInt;
                }
            }
        }

        if (count($attempts) >= $maxAttempts) {
            $oldest = min($attempts);
            $retryAfter = max(1, $windowSeconds - ($now - $oldest));
            flock($fh, LOCK_UN);
            fclose($fh);
            header('Retry-After: ' . $retryAfter);
            http_response_code(429);
            echo json_encode([
                'error' => 'Too many attempts. Please try again later.',
                'retryAfter' => $retryAfter,
            ]);
            exit;
        }

        $attempts[] = $now;
        ftruncate($fh, 0);
        rewind($fh);
        fwrite($fh, json_encode(['attempts' => $attempts]));
        fflush($fh);
        flock($fh, LOCK_UN);
    } finally {
        if (is_resource($fh)) {
            fclose($fh);
        }
    }

    // Probabilistic garbage collection for stale temp rate-limit buckets
    if (random_int(1, 100) === 1) {
        foreach (glob(sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'forenshield_rl_*.json') ?: [] as $f) {
            if (@filemtime($f) < time() - 3600) {
                @unlink($f);
            }
        }
    }
}

/**
 * Enforces fixed-window rate limiting per IP + email (default: 5 tries per 15 min).
 * Stops execution with HTTP 429 JSON response (including retryAfter) when exceeded.
 */
function enforceRateLimit(string $action, string $email, int $maxAttempts = 5, int $windowSeconds = 900): void
{
    $ip = $_SERVER['REMOTE_ADDR'] ?? 'unknown';
    $normalizedEmail = strtolower(trim($email));
    _enforceRateLimitBucket($action, $action . '|' . $ip . '|' . $normalizedEmail, $maxAttempts, $windowSeconds);
}

/**
 * Enforces fixed-window rate limiting by email alone regardless of client IP.
 */
function enforceEmailRateLimit(string $action, string $email, int $maxAttempts = 5, int $windowSeconds = 900): void
{
    $normalizedEmail = strtolower(trim($email));
    _enforceRateLimitBucket($action, $action . '|email_only|' . $normalizedEmail, $maxAttempts, $windowSeconds);
}
