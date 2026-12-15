<?php

require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/require_auth.php';
require_once __DIR__ . '/cloudinary_helper.php';

$userId = requireAuth();

if (!isset($_FILES['image']) || $_FILES['image']['error'] !== UPLOAD_ERR_OK) {
    http_response_code(400);
    echo json_encode(['error' => 'No image uploaded or upload error.']);
    exit;
}

$fileSize = $_FILES['image']['size'];
if ($fileSize > 5 * 1024 * 1024) { // 5MB limit
    http_response_code(400);
    echo json_encode(['error' => 'File size exceeds the 5MB limit.']);
    exit;
}

$finfo = finfo_open(FILEINFO_MIME_TYPE);
$mimeType = finfo_file($finfo, $_FILES['image']['tmp_name']);
finfo_close($finfo);

$allowedMimeTypes = ['image/jpeg', 'image/png', 'image/webp'];
if (!in_array($mimeType, $allowedMimeTypes)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid file type. Only JPEG, PNG, and WebP are allowed.']);
    exit;
}

$fileTmpPath = $_FILES['image']['tmp_name'];
$folder = $_POST['folder'] ?? 'forenshield/general';

try {
    $upload = cloudinarySignedRequest(
        'auto',
        'upload',
        [
            'folder' => $folder,
            'overwrite' => true,
        ],
        $fileTmpPath,
        $mimeType
    );

    $url = $upload['secure_url'] ?? ($upload['url'] ?? '');
    $publicId = $upload['public_id'] ?? '';

    echo json_encode([
        'success' => true,
        'url' => $url,
        'public_id' => $publicId
    ]);

} catch (Exception $e) {
    http_response_code(500);
    error_log('[API Error] ' . $e->getMessage());
    echo json_encode(['error' => 'An internal server error occurred.']);
}
