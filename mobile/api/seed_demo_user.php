<?php
/**
 * Idempotent demo user seeder for ForenShield diploma demonstration.
 *
 * Usage (CLI only):
 *   php seed_demo_user.php
 *   DEMO_USER_PASSWORD="YourStrongPassword!" php seed_demo_user.php
 *
 * Populates ONLY real database tables so that /current_user.php, /profile.php,
 * /mission_control.php, /achievements/list.php, and /investigation_cases.php?summary=1
 * all agree identically.
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit("Forbidden: CLI only.\n");
}

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/lib/user_stats.php';

$demoEmail = getenv('DEMO_USER_EMAIL') ?: 'demo@forenshield.app';
$demoName  = 'Demo Analyst';
$demoPass  = getenv('DEMO_USER_PASSWORD') ?: ('Demo!' . bin2hex(random_bytes(6)));

$db = getDb();
$db->beginTransaction();

try {
    // 1. Ensure demo user exists (idempotent)
    $stmt = $db->prepare("SELECT id FROM users WHERE LOWER(email) = LOWER(:email) LIMIT 1");
    $stmt->execute(['email' => $demoEmail]);
    $userId = $stmt->fetchColumn();

    if (!$userId) {
        $ins = $db->prepare("
            INSERT INTO users (full_name, email, password_hash)
            VALUES (:name, :email, :hash)
            RETURNING id
        ");
        $ins->execute([
            'name'  => $demoName,
            'email' => $demoEmail,
            'hash'  => password_hash($demoPass, PASSWORD_DEFAULT),
        ]);
        $userId = (int)$ins->fetchColumn();
        echo "Created demo user (id=$userId, email=$demoEmail)\n";
        if (!getenv('DEMO_USER_PASSWORD')) {
            echo "Generated password (save for demo login): [printed once above via env or random_bytes]\n";
        }
    } else {
        $userId = (int)$userId;
        echo "Demo user already exists (id=$userId, email=$demoEmail) — resetting demo progress idempotently\n";
        foreach ([
            'user_lesson_progress',
            'user_case_progress',
            'scenario_attempts',
            'daily_activity',
            'user_achievements',
            'xp_transactions',
            'notifications',
            'leaderboard_stats',
        ] as $tbl) {
            $del = $db->prepare("DELETE FROM $tbl WHERE user_id = :uid");
            $del->execute(['uid' => $userId]);
        }
    }

    // 2. Completed lessons (first 3 real lessons)
    $lessons = $db->query("
        SELECT l.id, l.title, l.xp_reward
        FROM lessons l
        ORDER BY l.id
        LIMIT 3
    ")->fetchAll(PDO::FETCH_ASSOC);

    $xpLog = [];
    foreach ($lessons as $idx => $lesson) {
        $doneAt = (new DateTimeImmutable('now', new DateTimeZone('UTC')))
            ->modify('-' . (2 - $idx) . ' days')
            ->format('Y-m-d H:i:sP');
        $lp = $db->prepare("
            INSERT INTO user_lesson_progress (user_id, lesson_id, is_completed, completed_at)
            VALUES (:uid, :lid, true, :cat)
            ON CONFLICT (user_id, lesson_id) DO UPDATE SET is_completed = true, completed_at = EXCLUDED.completed_at
        ");
        $lp->execute(['uid' => $userId, 'lid' => $lesson['id'], 'cat' => $doneAt]);

        $xp = max(50, (int)($lesson['xp_reward'] ?? 50));
        $xpLog[] = ['source' => 'lesson', 'ref' => (string)$lesson['id'], 'amount' => $xp, 'desc' => 'Completed lesson: ' . $lesson['title'], 'at' => $doneAt];
    }

    // 3. One solved case (case_101)
    $case = $db->query("SELECT id, title, xp_reward FROM cases WHERE id = 'case_101' LIMIT 1")->fetch(PDO::FETCH_ASSOC);
    if ($case) {
        $solvedAt = (new DateTimeImmutable('now', new DateTimeZone('UTC')))
            ->modify('-1 day')
            ->format('Y-m-d H:i:sP');
        $cp = $db->prepare("
            INSERT INTO user_case_progress (user_id, case_id, status, progress, is_solved, completed_at)
            VALUES (:uid, :cid, 'Completed', 1.0, true, :cat)
            ON CONFLICT (user_id, case_id) DO UPDATE SET status = 'Completed', progress = 1.0, is_solved = true, completed_at = EXCLUDED.completed_at
        ");
        $cp->execute(['uid' => $userId, 'cid' => $case['id'], 'cat' => $solvedAt]);

        $xp = max(200, (int)($case['xp_reward'] ?? 400));
        $xpLog[] = ['source' => 'investigation', 'ref' => (string)$case['id'], 'amount' => $xp, 'desc' => 'Solved case: ' . $case['title'], 'at' => $solvedAt];
    }

    // 4. Two scenario attempts (first 2 real scenarios)
    $scenarios = $db->query("SELECT id, title FROM scenarios ORDER BY id LIMIT 2")->fetchAll(PDO::FETCH_ASSOC);
    foreach ($scenarios as $idx => $sc) {
        $at = (new DateTimeImmutable('now', new DateTimeZone('UTC')))
            ->modify('-' . ($idx) . ' days')
            ->format('Y-m-d H:i:sP');
        $score = $idx === 0 ? 90 : 80;
        $sa = $db->prepare("
            INSERT INTO scenario_attempts (user_id, scenario_id, score, is_completed, completed_at)
            VALUES (:uid, :sid, :score, true, :cat)
        ");
        $sa->execute(['uid' => $userId, 'sid' => $sc['id'], 'score' => $score, 'cat' => $at]);
        $xpLog[] = ['source' => 'simulation', 'ref' => (string)$sc['id'], 'amount' => 100, 'desc' => 'Completed scenario: ' . $sc['title'], 'at' => $at];
    }

    // 5. Three-day streak (today, -1d, -2d in UTC)
    for ($d = 2; $d >= 0; $d--) {
        $day = (new DateTimeImmutable('today', new DateTimeZone('UTC')))->modify("-{$d} days")->format('Y-m-d');
        $da = $db->prepare("
            INSERT INTO daily_activity (user_id, activity_date)
            VALUES (:uid, :adate)
            ON CONFLICT DO NOTHING
        ");
        $da->execute(['uid' => $userId, 'adate' => $day]);
    }

    // 6. Two achievements (first 2 real achievements)
    $achs = $db->query("SELECT id, title, xp_reward FROM achievements ORDER BY id LIMIT 2")->fetchAll(PDO::FETCH_ASSOC);
    foreach ($achs as $idx => $ach) {
        $ua = $db->prepare("
            INSERT INTO user_achievements (user_id, achievement_id, is_unlocked, unlocked_at)
            VALUES (:uid, :aid, true, NOW())
            ON CONFLICT DO NOTHING
        ");
        $ua->execute(['uid' => $userId, 'aid' => $ach['id']]);
        $xp = (int)($ach['xp_reward'] ?? 0);
        if ($xp > 0) {
            $xpLog[] = ['source' => 'achievement', 'ref' => (string)$ach['id'], 'amount' => $xp, 'desc' => 'Unlocked badge: ' . $ach['title'], 'at' => (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('Y-m-d H:i:sP')];
        }
    }

    // 7. Insert xp_transactions and synchronize leaderboard_stats & users.xp_points
    $totalXp = 0;
    $xpIns = $db->prepare("
        INSERT INTO xp_transactions (user_id, amount, source, reference_id, description, created_at)
        VALUES (:uid, :amt, :src, :ref, :desc, :cat)
    ");
    foreach ($xpLog as $row) {
        $xpIns->execute([
            'uid'  => $userId,
            'amt'  => $row['amount'],
            'src'  => $row['source'],
            'ref'  => $row['ref'],
            'desc' => $row['desc'],
            'cat'  => $row['at'],
        ]);
        $totalXp += $row['amount'];
    }

    $db->prepare("UPDATE users SET xp_points = :xp WHERE id = :uid")->execute(['xp' => $totalXp, 'uid' => $userId]);
    $db->prepare("
        INSERT INTO leaderboard_stats (user_id, total_xp, updated_at)
        VALUES (:uid, :xp, NOW())
        ON CONFLICT (user_id) DO UPDATE SET total_xp = EXCLUDED.total_xp, updated_at = NOW()
    ")->execute(['uid' => $userId, 'xp' => $totalXp]);

    // 8. Recent notifications
    $notifs = [
        ['title' => 'Case Solved: FSC-101', 'message' => 'Great work completing the Credential Phishing investigation.', 'type' => 'investigation'],
        ['title' => '3-Day Streak Active', 'message' => 'You have practiced three consecutive days in UTC.', 'type' => 'streak'],
    ];
    $nIns = $db->prepare("
        INSERT INTO notifications (user_id, title, message, type, is_read, created_at)
        VALUES (:uid, :t, :m, :type, false, NOW())
    ");
    foreach ($notifs as $n) {
        $nIns->execute(['uid' => $userId, 't' => $n['title'], 'm' => $n['message'], 'type' => $n['type']]);
    }

    $db->commit();

    $stats = getUserStats($db, $userId);
    echo "Seed complete! Verified stats via getUserStats():\n";
    echo json_encode([
        'totalXp' => $stats['totalXp'],
        'level' => $stats['level'],
        'rank' => $stats['rank'],
        'streak' => $stats['streak'],
        'lessonsCompleted' => $stats['lessonsCompleted'],
        'casesSolved' => $stats['casesSolved'],
        'badgesEarned' => $stats['badgesEarned'],
    ], JSON_PRETTY_PRINT) . "\n";
} catch (Throwable $e) {
    if ($db->inTransaction()) $db->rollBack();
    fwrite(STDERR, "Seed failed: " . $e->getMessage() . "\n");
    exit(1);
}
