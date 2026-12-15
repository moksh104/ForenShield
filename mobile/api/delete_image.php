<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';
require_once __DIR__ . '/cloudinary_helper.php';

$userId = requireAuth();

$data = json_decode(file_get_contents('php://input'), true);
$publicId = $data['public_id'] ?? null;

if (!$publicId) {
    http_response_code(400);
    echo json_encode(['error' => 'Missing public_id.']);
    exit;
}

try {
    $result = cloudinarySignedRequest(
        'image',
        'destroy',
        [
            'invalidate' => true,
            'public_id' => $publicId,
        ]
    );

    echo json_encode([
        'success' => true,
        'result' => $result
    ]);

} catch (Exception $e) {
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
