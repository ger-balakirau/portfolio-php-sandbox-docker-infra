<?php
$db = getenv('MYSQL_DATABASE') ?: 'app';
$env = getenv('APP_ENV') ?: 'local';
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>PHP Sandbox</title>
  <style>
    body { margin: 0; font: 16px/1.5 system-ui, sans-serif; background: #f6f7f9; color: #1d2430; }
    main { max-width: 760px; margin: 10vh auto; padding: 32px; background: #fff; border: 1px solid #d9dee7; border-radius: 8px; }
    code { background: #eef1f5; padding: 2px 6px; border-radius: 4px; }
  </style>
</head>
<body>
  <main>
    <h1>PHP sandbox is running</h1>
    <p>This demo page is served through nginx, Apache, and PHP-FPM.</p>
    <p>Environment: <code><?= htmlspecialchars($env, ENT_QUOTES) ?></code></p>
    <p>Database name: <code><?= htmlspecialchars($db, ENT_QUOTES) ?></code></p>
  </main>
</body>
</html>
