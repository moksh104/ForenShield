<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';

$userId = optionalAuth();

$lessonId = $_GET['id'] ?? null;
if (!$lessonId) {
    http_response_code(400);
    echo json_encode(['error' => 'Missing lesson ID']);
    exit;
}

$db = getDb();
$stmt = $db->prepare("
SELECT 
    l.id, 
    l.title, 
    l.duration_minutes, 
    l.content_type, 
    l.content_text, 
    l.image_url, 
    l.code_snippet, 
    l.code_language, 
    l.checklist, 
    l.lesson_order, 
    l.quiz_id,
    ulp.is_completed
FROM lessons l
LEFT JOIN user_lesson_progress ulp ON l.id = ulp.lesson_id AND ulp.user_id = :user_id
WHERE l.id = :lesson_id
");
$stmt->execute(['user_id' => $userId ?? 0, 'lesson_id' => $lessonId]);
$lRow = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$lRow) {
    http_response_code(404);
    echo json_encode(['error' => 'Lesson not found']);
    exit;
}

$lesson = [
    'id' => $lRow['id'],
    'title' => $lRow['title'],
    'duration_minutes' => (int)$lRow['duration_minutes'],
    'content_type' => $lRow['content_type'],
    'content_text' => $lRow['content_text'],
    'image_url' => $lRow['image_url'] ?? '',
    'code_snippet' => !empty(trim($lRow['code_snippet'] ?? '')) ? $lRow['code_snippet'] : null,
    'code_language' => !empty(trim($lRow['code_language'] ?? '')) ? $lRow['code_language'] : null,
    'checklist' => $lRow['checklist'] ? json_decode($lRow['checklist'], true) : [],
    'is_completed' => isset($lRow['is_completed']) && $lRow['is_completed'] ? true : false,
    'order' => (int)$lRow['lesson_order'],
    'quiz_id' => $lRow['quiz_id']
];

echo json_encode($lesson);
