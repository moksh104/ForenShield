<?php

/**
 * ForenShield Environment Loader & Production Error Defaults
 *
 * Ensures display_errors is disabled and loads local mobile/api/.env once.
 */

ini_set('display_errors', '0');
ini_set('display_startup_errors', '0');
ini_set('log_errors', '1');
error_reporting(E_ALL);

function loadForenShieldEnv(): void
{
    static $loaded = false;
    if ($loaded) {
        return;
    }
    $loaded = true;

    $localEnvPath = __DIR__ . '/.env';
    if (!is_file($localEnvPath)) {
        return;
    }

    $lines = @file($localEnvPath, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    if ($lines === false) {
        return;
    }

    foreach ($lines as $line) {
        $trimmed = trim($line);
        if ($trimmed === '' || $trimmed[0] === '#' || strpos($trimmed, '=') === false) {
            continue;
        }
        [$k, $v] = array_map('trim', explode('=', $trimmed, 2));
        if ($k === '') {
            continue;
        }
        $v = trim($v, "\"'");
        if (getenv($k) === false || getenv($k) === '') {
            putenv("$k=$v");
            $_ENV[$k] = $v;
        }
    }
}

loadForenShieldEnv();
