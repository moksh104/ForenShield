<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';
require_once __DIR__ . '/report_generator.php';

header('Content-Type: application/json');

// 1. Authenticate via JWT (Step 11 & 12)
$userId = requireAuth();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['error' => 'Method not allowed. Use POST.']);
    exit;
}

$rawInput = file_get_contents('php://input');
$data = json_decode($rawInput, true) ?? [];
$caseId = $data['case_id'] ?? ($_POST['case_id'] ?? null);

if (empty($caseId)) {
    http_response_code(400);
    echo json_encode(['error' => 'Missing required parameter: case_id']);
    exit;
}

try {
    $report = ReportGenerator::generate($userId, $caseId);
    http_response_code(200);
    echo json_encode([
        'success' => true,
        'message' => 'Incident report generated successfully.',
        'report' => $report
    ]);
} catch (InvalidArgumentException $e) {
    http_response_code(404);
    echo json_encode(['error' => $e->getMessage()]);
} catch (RuntimeException $e) {
    http_response_code(400);
    echo json_encode(['error' => $e->getMessage()]);
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode(['error' => 'Failed to generate incident report: ' . $e->getMessage()]);
}
