<?php
/**
 * ForenShield — Recent Activity Feed API
 *
 * GET /recent_activity.php
 * Returns the 10 most recent activity items across xp_transactions,
 * user_lesson_progress, scenario_attempts, and user_case_progress/verdicts.
 */

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';

use Firebase\JWT\JWT;
use Firebase\JWT\Key;

$authorization = '';
$headers = getallheaders();
if (isset($headers['Authorization'])) {
    $authorization = $headers['Authorization'];
} elseif (isset($headers['authorization'])) {
    $authorization = $headers['authorization'];
}

if (!$authorization || !preg_match('/Bearer\s+(\S+)/', $authorization, $matches)) {
    http_response_code(401);
    echo json_encode(['error' => 'Missing or invalid Authorization header.']);
    exit;
}

try {
    $decoded = JWT::decode($matches[1], new Key(JWT_SECRET, 'HS256'));
    $userId = (int)($decoded->sub ?? 0);
} catch (Exception $e) {
    $userId = 0;
}

if ($userId <= 0) {
    http_response_code(401);
    echo json_encode(['error' => 'Invalid or expired token.']);
    exit;
}

try {
    $db = getDb();

    $sql = "
        SELECT type, title, subtitle, xp, ts
        FROM (
            SELECT
                COALESCE(NULLIF(xt.event_type, ''), NULLIF(xt.action, ''), 'xp') AS type,
                COALESCE(NULLIF(xt.reason, ''), 'XP Earned') AS title,
                COALESCE(NULLIF(xt.source_module, ''), 'ForenShield') AS subtitle,
                COALESCE(xt.xp_earned, 0)::int AS xp,
                xt.created_at::timestamptz AS ts
            FROM xp_transactions xt
            WHERE xt.user_id = :uid

            UNION ALL

            SELECT
                'lesson' AS type,
                COALESCE(l.title, 'Completed Lesson') AS title,
                'Cyber Academy' AS subtitle,
                0::int AS xp,
                ulp.completed_at::timestamptz AS ts
            FROM user_lesson_progress ulp
            JOIN lessons l ON l.id = ulp.lesson_id
            WHERE ulp.user_id = :uid
              AND ulp.is_completed = true
              AND ulp.completed_at IS NOT NULL

            UNION ALL

            SELECT
                'simulation' AS type,
                COALESCE(s.title, 'Simulation Exercise') AS title,
                CASE
                    WHEN sa.status = 'completed' THEN 'Simulation Lab · Completed'
                    ELSE 'Simulation Lab · In Progress'
                END AS subtitle,
                COALESCE(sa.xp_earned, 0)::int AS xp,
                COALESCE(sa.completed_at, sa.last_activity_at, sa.started_at)::timestamptz AS ts
            FROM scenario_attempts sa
            JOIN scenarios s ON s.id = sa.scenario_id
            WHERE sa.user_id = :uid

            UNION ALL

            SELECT
                'verdict' AS type,
                COALESCE(c.title, 'Case Verdict') AS title,
                CASE
                    WHEN ucp.is_solved = true THEN 'Investigation Lab · Verdict Passed'
                    ELSE 'Investigation Lab · ' || COALESCE(NULLIF(ucp.status, ''), 'Submitted')
                END AS subtitle,
                CASE
                    WHEN ucp.is_solved = true THEN COALESCE(v.xp_reward, 0)::int
                    ELSE 0::int
                END AS xp,
                COALESCE(ucp.completed_at, NOW())::timestamptz AS ts
            FROM user_case_progress ucp
            JOIN cases c ON c.id = ucp.case_id
            LEFT JOIN verdicts v ON v.case_id = ucp.case_id
            WHERE ucp.user_id = :uid
              AND ucp.completed_at IS NOT NULL
        ) combined
        WHERE ts IS NOT NULL
        ORDER BY ts DESC
        LIMIT 10
    ";

    $stmt = $db->prepare($sql);
    $stmt->execute(['uid' => $userId]);
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

    $activities = [];
    foreach ($rows as $row) {
        $isoTime = '';
        if (!empty($row['ts'])) {
            $tsVal = strtotime($row['ts']);
            $isoTime = $tsVal ? date(DATE_ATOM, $tsVal) : (string)$row['ts'];
        }
        $activities[] = [
            'type' => (string)$row['type'],
            'title' => (string)$row['title'],
            'subtitle' => (string)$row['subtitle'],
            'xp' => (int)$row['xp'],
            'timestamp' => $isoTime,
        ];
    }

    echo json_encode([
        'success' => true,
        'activities' => $activities,
    ]);
} catch (Exception $e) {
    error_log('[recent_activity] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Failed to load recent activity.']);
}
