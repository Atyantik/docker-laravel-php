<?php
// Minimal FastCGI client. Sends one POST to PHP-FPM on port 9000 and prints the response body.
// Usage: php fpm-request.php <script path> <request body>
[, $script, $body] = $argv;

$record = fn (int $type, string $data): string => pack('CCnnCC', 1, $type, 1, strlen($data), 0, 0) . $data;
$params = '';
foreach ([
    'SCRIPT_FILENAME' => $script,
    'SCRIPT_NAME' => '/' . basename($script),
    'REQUEST_URI' => '/' . basename($script),
    'REQUEST_METHOD' => 'POST',
    'SERVER_PROTOCOL' => 'HTTP/1.1',
    'CONTENT_TYPE' => 'application/x-www-form-urlencoded',
    'CONTENT_LENGTH' => (string) strlen($body),
] as $name => $value) {
    $params .= chr(strlen($name)) . chr(strlen($value)) . $name . $value;
}

$socket = stream_socket_client('tcp://127.0.0.1:9000', $code, $message, 5) ?: exit(1);
stream_set_timeout($socket, 30);
fwrite($socket, $record(1, pack('nCx5', 1, 0)) . $record(4, $params) . $record(4, '') . $record(5, $body) . $record(5, ''));

$out = '';
while (strlen($head = (string) stream_get_contents($socket, 8)) === 8) {
    $h = unpack('Cversion/Ctype/nid/nlength/Cpadding', $head);
    $data = $h['length'] ? stream_get_contents($socket, $h['length']) : '';
    if ($h['padding']) {
        stream_get_contents($socket, $h['padding']);
    }
    if ($h['type'] === 6) {
        $out .= $data;
    } elseif ($h['type'] === 7) {
        fwrite(STDERR, $data);
    } elseif ($h['type'] === 3) {
        break;
    }
}
echo explode("\r\n\r\n", $out, 2)[1] ?? exit(1);
