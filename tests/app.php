<?php
// Runs inside PHP-FPM during the image test. Prints "ok <version>" or the failed checks.
error_reporting(E_ALL);
set_error_handler(function ($level, $message, $file, $line) {
    throw new ErrorException($message, 0, $level, $file, $line);
});

$checks = [
    'runs under FPM' => fn () => PHP_SAPI === 'fpm-fcgi',
    'receives POST data' => fn () => ($_POST['ping'] ?? '') === 'pong',
    'OPcache is on' => fn () => opcache_get_status(false)['opcache_enabled'] === true,
    // CVE-2026-150691 needs the JIT, so images must ship with it off.
    'JIT is off' => fn () => (opcache_get_status(false)['jit']['on'] ?? false) === false,
    'gd writes JPEG, PNG and FreeType is in' => function () {
        $image = imagecreatetruecolor(8, 8);
        ob_start();
        $ok = imagejpeg($image) && imagepng($image) && gd_info()['FreeType Support'];
        ob_end_clean();
        return $ok;
    },
    'intl formats numbers' => fn () => (new NumberFormatter('en_IN', NumberFormatter::DECIMAL))->format(1234567) === '12,34,567',
    'sqlite works' => fn () => (new PDO('sqlite::memory:'))->query('select 41 + 1')->fetchColumn() == 42,
    'zip works' => function () {
        $file = tempnam(sys_get_temp_dir(), 'zip');
        $zip = new ZipArchive();
        $zip->open($file, ZipArchive::OVERWRITE);
        $zip->addFromString('a', 'b');
        $zip->close();
        return $zip->open($file) === true && $zip->getFromName('a') === 'b' && unlink($file);
    },
    'redis client loads' => fn () => is_object(new Redis()),
    'mongodb encodes BSON' => fn () => MongoDB\BSON\Document::fromPHP(['a' => 1])->get('a') === 1,
];
if (extension_loaded('imagick')) {
    $checks['imagick writes PNG'] = function () {
        $image = new Imagick();
        $image->newImage(8, 8, 'red', 'png');
        return str_starts_with($image->getImageBlob(), "\x89PNG");
    };
}
if (extension_loaded('apcu')) {
    $checks['apcu stores values'] = fn () => apcu_store('k', 7) && apcu_fetch('k') === 7;
}
if (extension_loaded('memcached')) {
    $checks['memcached client loads'] = fn () => (new Memcached())->addServer('127.0.0.1', 11211);
}
if (extension_loaded('soap')) {
    $checks['soap client loads'] = fn () => is_object(new SoapClient(null, ['location' => 'http://localhost', 'uri' => 'x']));
}
if (extension_loaded('xdebug')) {
    $checks['xdebug is off'] = fn () => xdebug_info('mode') === [];
}

$failed = [];
foreach ($checks as $name => $check) {
    try {
        $error = $check() ? null : 'returned false';
    } catch (Throwable $e) {
        $error = $e->getMessage();
    }
    if ($error !== null) {
        $failed[] = "$name: $error";
    }
}
echo $failed ? 'FAILED ' . implode('; ', $failed) : 'ok ' . PHP_VERSION;
