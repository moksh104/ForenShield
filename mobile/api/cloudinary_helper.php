<?php

/**
 * Signed REST helper for Cloudinary image upload/destroy without external SDKs.
 */
function cloudinarySignedRequest(string $resourceType, string $action, array $signedParams, ?string $filePath = null, ?string $mimeType = null): array
{
    $cloudName = CLOUDINARY_CLOUD_NAME;
    $apiKey = CLOUDINARY_API_KEY;
    $apiSecret = CLOUDINARY_API_SECRET;

    if (!$cloudName || !$apiKey || !$apiSecret) {
        throw new RuntimeException('Cloudinary credentials are not configured.');
    }

    $signedParams['timestamp'] = time();
    ksort($signedParams);

    $parts = [];
    foreach ($signedParams as $k => $v) {
        if ($v === '' || $v === null) {
            continue;
        }
        $parts[] = $k . '=' . (is_bool($v) ? ($v ? 'true' : 'false') : (string)$v);
    }
    $signature = sha1(implode('&', $parts) . $apiSecret);

    $postFields = [];
    foreach ($signedParams as $k => $v) {
        if ($v === '' || $v === null) {
            continue;
        }
        $postFields[$k] = is_bool($v) ? ($v ? 'true' : 'false') : (string)$v;
    }
    $postFields['api_key'] = $apiKey;
    $postFields['signature'] = $signature;

    if ($filePath !== null) {
        $postFields['file'] = new CURLFile($filePath, $mimeType ?: 'application/octet-stream', basename($filePath));
    }

    $url = sprintf('https://api.cloudinary.com/v1_1/%s/%s/%s', rawurlencode($cloudName), $resourceType, $action);

    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_POST           => true,
        CURLOPT_POSTFIELDS     => $postFields,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CONNECTTIMEOUT => 5,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_SSL_VERIFYPEER => true,
    ]);

    $body = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $curlErr = curl_error($ch);
    curl_close($ch);

    if ($body === false) {
        throw new RuntimeException('Cloudinary connection error: ' . $curlErr);
    }

    $decoded = json_decode($body, true);
    if (!is_array($decoded)) {
        throw new RuntimeException("Cloudinary returned invalid response (HTTP $httpCode).");
    }

    if ($httpCode < 200 || $httpCode >= 300) {
        $msg = $decoded['error']['message'] ?? "HTTP $httpCode";
        throw new RuntimeException('Cloudinary error: ' . $msg);
    }

    return $decoded;
}
