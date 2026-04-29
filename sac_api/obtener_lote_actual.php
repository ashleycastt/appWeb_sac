<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}


include 'conexion.php';


$codigo = $_POST['codigo_barras'];
$fecha = $_POST['fecha_caducidad'];

$query = "SELECT cantidad
          FROM lotes_productos
          WHERE codigo_barras = $1
          AND fecha_caducidad = $2
          AND estado='activo'";

$result = pg_query_params($conn, $query, [$codigo, $fecha]);

if ($row = pg_fetch_assoc($result)) {

    echo json_encode([
        "existe" => true,
        "cantidad" => intval($row['cantidad'])
    ]);

} else {

    echo json_encode([
        "existe" => false,
        "cantidad" => 0
    ]);

}
?>