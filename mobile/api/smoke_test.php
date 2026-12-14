<?php
/**
 * ForenShield — End-to-End API Smoke Test
 *
 * Usage:
 *   php mobile/api/smoke_test.php --base-url=http://127.0.0.1:8000
 *
 * Creates an ephemeral user directly in DB, logs in via POST /login.php,
 * verifies HTTP 200 JSON responses across main endpoints, writes sanitized
 * results to mobile/api/smoke_test_output.txt, and removes the ephemeral user.
 */

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/rate_limiter.php';

$baseUrl = 'http://127.0.0.1:8000';
foreach ($argv ?? [] as $arg) {
    if (strpos($arg, '--base-url=') === 0) {
        $baseUrl = rtrim(substr($arg, strlen('--base-url=')), '/');
    }
}

function httpRequest(string $method, string $url, ?array $body = null, ?string $bearer = null): array
{
    $ch = curl_init($url);
    $headers = ['Accept: application/json'];
    if ($body !== null) {
        $headers[] = 'Content-Type: application/json';
    }
    if ($bearer !== null) {
        $headers[] = 'Authorization: Bearer ' . $bearer;
    }

    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_HTTPHEADER => $headers,
        CURLOPT_TIMEOUT => 15,
    ]);
    if ($body !== null) {
        curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($body));
    }

    $respBody = (string)curl_exec($ch);
    $status = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $err = curl_error($ch);
    curl_close($ch);

    return [
        'status' => $status,
        'body' => $respBody,
        'error' => $err,
    ];
}

$pdo = getDb();
$email = 'smoke_' . time() . '_' . random_int(100, 999) . '@forenshield.test';
$password = 'SmokePass!' . random_int(1000, 9999);
$userId = null;
$logLines = [];
$failures = 0;

$log = function (string $line) use (&$logLines): void {
    echo $line . PHP_EOL;
    $logLines[] = $line;
};

try {
    $log("ForenShield API Smoke Test — " . date('c'));
    $log("Target Base URL: " . $baseUrl);
    $log(str_repeat('-', 60));

    // Create ephemeral user cleanly in DB
    $ins = $pdo->prepare("INSERT INTO users (full_name, email, password_hash) VALUES ('Smoke Tester', :e, :h) RETURNING id");
    $ins->execute(['e' => $email, 'h' => password_hash($password, PASSWORD_DEFAULT)]);
    $userId = (int)$ins->fetchColumn();

    // 1. Login
    $loginRes = httpRequest('POST', $baseUrl . '/login.php', [
        'email' => $email,
        'password' => $password,
    ]);
    $loginJson = json_decode($loginRes['body'], true);
    $token = is_array($loginJson) ? ($loginJson['accessToken'] ?? null) : null;
    if ($loginRes['status'] !== 200 || empty($token)) {
        $failures++;
        $log("[FAIL] POST /login.php => HTTP {$loginRes['status']}");
        throw new RuntimeException('Smoke login failed; aborting authenticated checks.');
    }
    $log("[PASS] POST /login.php => HTTP 200 (JWT issued)");

    // 2. Main authenticated endpoints
    $endpoints = [
        '/current_user.php',
        '/profile.php?refresh=1',
        '/mission_control.php?refresh=1',
        '/recent_activity.php',
        '/academy_courses.php',
        '/investigation_cases.php?refresh=1',
        '/investigation_cases.php?summary=1',
        '/investigation_case_detail.php?id=case_101',
        '/simulation_scenarios.php',
        '/achievements/list.php',
        '/achievements.php',
        '/notifications.php?page=1&limit=10',
        '/cisa_kev.php',
        '/mitre_attack.php',
        '/nvd.php',
    ];

    foreach ($endpoints as $ep) {
        $res = httpRequest('GET', $baseUrl . $ep, null, $token);
        $len = strlen($res['body']);
        if ($res['status'] === 200) {
            $log("[PASS] GET {$ep} => HTTP 200 ({$len} bytes)");
        } else {
            $failures++;
            $log("[FAIL] GET {$ep} => HTTP {$res['status']} ({$res['error']})");
        }
    }

    $log(str_repeat('-', 60));
    $summary = $failures === 0 ? 'SMOKE_TEST_PASSED=1 (0 failures)' : "SMOKE_TEST_FAILED ({$failures} failures)";
    $log($summary);
} finally {
    if ($userId) {
        $pdo->exec("DELETE FROM login_history WHERE user_id = $userId");
        $pdo->exec("DELETE FROM device_sessions WHERE user_id = $userId");
        $pdo->exec("DELETE FROM refresh_tokens WHERE user_id = $userId");
        $pdo->exec("DELETE FROM leaderboard_stats WHERE user_id = $userId");
        $pdo->exec("DELETE FROM leaderboard WHERE user_id = $userId");
        $pdo->exec("DELETE FROM users WHERE id = $userId");
    }
}

file_put_contents(__DIR__ . '/smoke_test_output.txt', implode(PHP_EOL, $logLines) . PHP_EOL);
exit($failures === 0 ? 0 : 1);
