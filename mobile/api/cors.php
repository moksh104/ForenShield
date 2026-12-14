<?php

require_once __DIR__ . '/env_loader.php';

// ======================================================================
// Universal getallheaders() Polyfill (for CLI, FastCGI, Windows PHP dev server)
// ======================================================================
if (!function_exists('getallheaders')) {
    function getallheaders() {
        $headers = [];
        foreach ($_SERVER as $name => $value) {
            if (substr($name, 0, 5) == 'HTTP_') {
                $headerName = str_replace(' ', '-', ucwords(strtolower(str_replace('_', ' ', substr($name, 5)))));
                $headers[$headerName] = $value;
            } elseif ($name === 'CONTENT_TYPE') {
                $headers['Content-Type'] = $value;
            } elseif ($name === 'CONTENT_LENGTH') {
                $headers['Content-Length'] = $value;
            } elseif ($name === 'AUTHORIZATION') {
                $headers['Authorization'] = $value;
            }
        }
        if (!isset($headers['Authorization'])) {
            if (isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) {
                $headers['Authorization'] = $_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
            } elseif (isset($_SERVER['PHP_AUTH_USER'])) {
                $headers['Authorization'] = 'Basic ' . base64_encode($_SERVER['PHP_AUTH_USER'] . ':' . ($_SERVER['PHP_AUTH_PW'] ?? ''));
            }
        }
        return $headers;
    }
}

// ======================================================================
// Strict Allowlist CORS Policy for ForenShield API
// ======================================================================

$allowedOrigins = array_values(array_filter(
    array_map('trim', explode(',', getenv('ALLOWED_ORIGINS') ?: '')),
    fn($o) => $o !== '' && $o !== '*'
));

$requestOrigin = trim($_SERVER['HTTP_ORIGIN'] ?? '');
$originAllowed = $requestOrigin !== '' && in_array($requestOrigin, $allowedOrigins, true);

if (!headers_sent()) {
    if ($originAllowed) {
        header('Access-Control-Allow-Origin: ' . $requestOrigin);
        header('Access-Control-Allow-Credentials: true');
        header('Vary: Origin');
    }
    header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With, Accept, Origin');
    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
    header('Content-Type: application/json; charset=UTF-8');
}

if (isset($_SERVER['REQUEST_METHOD']) && $_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    if ($requestOrigin !== '' && !$originAllowed) {
        http_response_code(403);
        echo json_encode(['error' => 'Origin not allowed.']);
        exit();
    }
    http_response_code(200);
    exit();
}
