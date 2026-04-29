<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}

include 'conexion.php';

$query = "SELECT id_empleado, usuario FROM empleados";
$result = pg_query($conn, $query);

$empleados = [];

while ($row = pg_fetch_assoc($result)) {
    $empleados[] = $row;
}

echo json_encode($empleados);
?>