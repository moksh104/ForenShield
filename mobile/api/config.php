<?php

date_default_timezone_set('UTC');

require_once __DIR__ . '/vendor/autoload.php';
require_once __DIR__ . '/env_loader.php';

function failMissingConfig(string $missingKey): void
{
    error_log("[ForenShield Config Error] Missing required environment variable: $missingKey");
    if (!headers_sent()) {
        header('Content-Type: application/json; charset=UTF-8');
        http_response_code(500);
    }
    die(json_encode(['error' => 'Server configuration error.']));
}

function requireEnvValue(string $key): string
{
    $val = getenv($key);
    if ($val === false || trim($val) === '') {
        failMissingConfig($key);
    }
    return trim($val);
}

// ======================================
// ENV-ONLY SECRETS & API KEYS
// ======================================

define('JWT_SECRET', requireEnvValue('JWT_SECRET'));
define('OTP_PEPPER', requireEnvValue('OTP_PEPPER'));
define('CLOUDINARY_CLOUD_NAME', requireEnvValue('CLOUDINARY_CLOUD_NAME'));
define('CLOUDINARY_API_KEY', requireEnvValue('CLOUDINARY_API_KEY'));
define('CLOUDINARY_API_SECRET', requireEnvValue('CLOUDINARY_API_SECRET'));
define('VT_API_KEY', requireEnvValue('VT_API_KEY'));

// Validate required DB credentials upfront
requireEnvValue('DB_HOST');
requireEnvValue('DB_NAME');
requireEnvValue('DB_USER');
requireEnvValue('DB_PASS');

// ======================================
// DATABASE CONNECTION
// ======================================

function getDb()
{
    $host = requireEnvValue('DB_HOST');
    $port = getenv('DB_PORT') ?: '5432';
    $database = requireEnvValue('DB_NAME');
    $username = requireEnvValue('DB_USER');
    $password = requireEnvValue('DB_PASS');
    $endpoint = getenv('DB_ENDPOINT') ?: '';
    $sslmode = getenv('DB_SSL_MODE') ?: 'require';

    try {
        $options = !empty($endpoint) ? ";options=endpoint={$endpoint}" : "";
        $dsn = sprintf(
            "pgsql:host=%s;port=%s;dbname=%s;sslmode=%s%s",
            $host,
            $port,
            $database,
            $sslmode,
            $options
        );

        return new PDO(
            $dsn,
            $username,
            $password,
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
                PDO::ATTR_PERSISTENT => false,
                PDO::ATTR_TIMEOUT => 8,
            ]
        );
    } catch (PDOException $e) {
        error_log('[DB Connection Error] ' . $e->getMessage());
        if (!headers_sent()) {
            header('Content-Type: application/json; charset=UTF-8');
            http_response_code(500);
        }
        die(json_encode(['error' => 'Database connection failed. Please try again later.']));
    }
}
