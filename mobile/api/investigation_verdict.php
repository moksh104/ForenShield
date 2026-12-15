<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';
require_once __DIR__ . '/xp_service.php';

$userId = requireAuth();
$data = json_decode(file_get_contents('php://input'), true) ?? [];

function parseStrictIntIndex($val): ?int
{
    if (is_int($val)) {
        return $val;
    }
    if (is_string($val) && preg_match('/^-?\d+$/', trim($val))) {
        return (int)trim($val);
    }
    return null;
}

$caseId = isset($data['case_id']) ? trim((string)$data['case_id']) : '';
$hasSingle = array_key_exists('selected_verdict_index', $data) && $data['selected_verdict_index'] !== null;
$hasMulti = array_key_exists('selected_verdict_indices', $data) && is_array($data['selected_verdict_indices']);

if ($caseId === '' || (!$hasSingle && !$hasMulti)) {
    http_response_code(400);
    echo json_encode(['error' => 'Missing case_id or selected_verdict_index']);
    exit;
}

$chosenIndex = null;
$indicesToValidate = [];
if ($hasSingle) {
    $parsed = parseStrictIntIndex($data['selected_verdict_index']);
    if ($parsed === null) {
        http_response_code(400);
        echo json_encode(['error' => 'selected_verdict_index must be a valid integer']);
        exit;
    }
    $chosenIndex = $parsed;
    $indicesToValidate[] = $parsed;
} else {
    $rawArr = $data['selected_verdict_indices'];
    if (count($rawArr) !== 1) {
        http_response_code(400);
        echo json_encode(['error' => 'Exactly one verdict option index must be selected']);
        exit;
    }
    foreach ($rawArr as $item) {
        $parsed = parseStrictIntIndex($item);
        if ($parsed === null) {
            http_response_code(400);
            echo json_encode(['error' => 'selected_verdict_indices must contain valid integers']);
            exit;
        }
        $indicesToValidate[] = $parsed;
    }
    $chosenIndex = $indicesToValidate[0];
}

try {
    $db = getDb();

    // 1. Fetch the verdict answer key from the database
    $stmt = $db->prepare("SELECT id, options, correct_option_index, explanation_text, xp_reward FROM verdicts WHERE case_id = :case_id LIMIT 1");
    $stmt->execute(['case_id' => $caseId]);
    $verdict = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$verdict) {
        http_response_code(404);
        echo json_encode(['error' => 'No verdict found for this case']);
        exit;
    }

    $options = json_decode((string)$verdict['options'], true) ?? [];
    if (!is_array($options) || count($options) === 0) {
        http_response_code(500);
        echo json_encode(['error' => 'Invalid verdict configuration']);
        exit;
    }

    $optionCount = count($options);
    foreach ($indicesToValidate as $idxVal) {
        if ($idxVal < 0 || $idxVal >= $optionCount) {
            http_response_code(400);
            echo json_encode(['error' => 'Selected verdict index is out of bounds']);
            exit;
        }
    }

    // 2. Server-side single-choice evaluation — NEVER trust client-supplied score
    $correctIdx = (int)$verdict['correct_option_index'];
    $isCorrect = ($chosenIndex === $correctIdx);
    $score = $isCorrect ? 100 : 0;
    $verdictStatus = $isCorrect ? 'CORRECT' : 'INCORRECT';
    $progress = $isCorrect ? 1.0 : 0.5;
    $status = $isCorrect ? 'Completed' : 'Failed';

    // 3. Monotonic investigation progress upsert:
    //    Once solved, wrong retries cannot un-solve, lower progress, or alter completed_at.
    $upsert = $db->prepare("
        INSERT INTO user_case_progress (user_id, case_id, progress, status, is_solved, completed_at)
        VALUES (:user_id, :case_id, :progress, :status, :is_solved, CASE WHEN :is_solved_ts THEN CURRENT_TIMESTAMP ELSE NULL END)
        ON CONFLICT (user_id, case_id) DO UPDATE SET
            is_solved    = user_case_progress.is_solved OR EXCLUDED.is_solved,
            progress     = GREATEST(user_case_progress.progress, EXCLUDED.progress),
            status       = CASE WHEN user_case_progress.is_solved OR EXCLUDED.is_solved
                                THEN 'Completed' ELSE EXCLUDED.status END,
            completed_at = CASE WHEN user_case_progress.is_solved THEN user_case_progress.completed_at
                                ELSE EXCLUDED.completed_at END
    ");
    $upsert->bindValue(':user_id', $userId, PDO::PARAM_INT);
    $upsert->bindValue(':case_id', $caseId, PDO::PARAM_STR);
    $upsert->bindValue(':progress', (string)$progress, PDO::PARAM_STR);
    $upsert->bindValue(':status', $status, PDO::PARAM_STR);
    $upsert->bindValue(':is_solved', $isCorrect, PDO::PARAM_BOOL);
    $upsert->bindValue(':is_solved_ts', $isCorrect, PDO::PARAM_BOOL);
    $upsert->execute();

    // Invalidate short-lived user caches so subsequent list/profile requests reflect latest state
    foreach (['foren_cases_', 'foren_mc_', 'foren_prof_'] as $prefix) {
        @unlink(sys_get_temp_dir() . DIRECTORY_SEPARATOR . $prefix . $userId . '.json');
    }

    // 4. Award XP via centralised service (handles idempotency, leaderboard, achievements)
    $xpResult = ['duplicate' => false, 'xp_added' => 0, 'bonus_xp' => 0, 'new_achievements' => []];
    if ($isCorrect && (int)$verdict['xp_reward'] > 0) {
        $xpResult = awardXp(
            $db,
            $userId,
            (int)$verdict['xp_reward'],
            'Solved investigation case: ' . $caseId,
            'investigation_completed',
            'Investigation Lab',
            $caseId
        );
    }

    $responseExplanation = $isCorrect
        ? (string)($verdict['explanation_text'] ?? '')
        : 'Not quite. Review the evidence artifacts and timeline timestamps carefully before re-submitting your verdict.';

    echo json_encode([
        'verdict_status'   => $verdictStatus,
        'score'            => $score,
        'is_correct'       => $isCorrect,
        'explanation_text' => $responseExplanation,
        'xp_earned'        => $xpResult['xp_added'],
        'bonus_xp'         => $xpResult['bonus_xp'],
        'was_duplicate'    => $xpResult['duplicate'],
        'new_achievements' => $xpResult['new_achievements'],
    ]);

} catch (Throwable $e) {
    error_log('[investigation_verdict] Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Internal server error while processing verdict']);
}
