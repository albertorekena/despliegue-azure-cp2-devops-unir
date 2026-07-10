<?php
$counterFile = __DIR__ . "/contador.txt";

$handle = fopen($counterFile, "c+");
if ($handle === false) {
    http_response_code(500);
    die("No se pudo abrir el fichero de contador.");
}

// Block concurrent requests
flock($handle, LOCK_EX);

// Read the file and add 1 to the count
$contents = stream_get_contents($handle);
$count = (int) trim($contents);
$count++;

// Move the cursor to the begining of the file
rewind($handle);
// Empty the file
ftruncate($handle, 0);
// Write the new value
fwrite($handle, (string) $count);
fflush($handle);

// Unblock
flock($handle, LOCK_UN);

fclose($handle);
?>
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>App2 - Apache en AKS</title>
</head>
<body>
  <h1>Caso Práctico 2 - App2</h1>
  <p>Servidor Apache (PHP) desplegado en AKS con almacenamiento persistente.</p>
  <p><strong>Número de visitas: <u><?= htmlspecialchars((string) $count) ?></u></strong></p>
</body>
</html>
