<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}

include 'conexion.php';

$id = $_POST['id_asignacion'];

$query = "DELETE FROM asignaciones_areas WHERE id_asignacion = $1";

$result = pg_query_params($conn, $query, [$id]);

echo json_encode(["success" => $result ? true : false]);
?>