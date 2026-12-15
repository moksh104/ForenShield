<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';

$userId = optionalAuth();

$evidenceId = $_GET['id'] ?? null;
if (!$evidenceId) {
    http_response_code(400);
    echo json_encode(['error' => 'Missing evidence ID']);
    exit;
}

$db = getDb();
$stmt = $db->prepare("
SELECT 
    id, 
    title, 
    evidence_type, 
    content_text, 
    metadata_map, 
    evidence_timestamp
FROM evidence
WHERE id = :id
");
$stmt->execute(['id' => $evidenceId]);
$eRow = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$eRow) {
    http_response_code(404);
    echo json_encode(['error' => 'Evidence not found']);
    exit;
}

if ($userId !== null && $userId > 0) {
    $db->prepare("
        INSERT INTO user_evidence_views (user_id, evidence_id, viewed_at)
        VALUES (:uid, :eid, NOW())
        ON CONFLICT (user_id, evidence_id) DO NOTHING
    ")->execute([
        'uid' => $userId,
        'eid' => $evidenceId,
    ]);
    @unlink(sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'foren_prof_' . $userId . '.json');
    @unlink(sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'foren_mc_' . $userId . '.json');
}

$evidence = [
    'id' => $eRow['id'],
    'title' => $eRow['title'],
    'type' => $eRow['evidence_type'],
    'content_text' => $eRow['content_text'],
    'metadata_map' => $eRow['metadata_map'] ? json_decode($eRow['metadata_map'], true) : [],
    'is_reviewed' => true,
    'timestamp' => $eRow['evidence_timestamp']
];

echo json_encode($evidence);
