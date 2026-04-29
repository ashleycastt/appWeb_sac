<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}

include 'conexion.php';

if (!isset($_POST['id_empleado'])) {
    echo json_encode([
        "success" => false,
        "message" => "Falta id_empleado"
    ]);
    exit;
}

$id_empleado = $_POST['id_empleado'];
$fecha_hoy = date('Y-m-d');

$query = "SELECT 
            p.nombre_producto AS nombre,
            a.nombre_area AS area,
            pr.nombre_proveedor AS proveedor,
            l.cantidad,
            l.fecha_caducidad,
            l.fecha_registro
          FROM lotes_productos l
          JOIN productos p ON p.codigo_barras = l.codigo_barras
          JOIN areas a ON a.id_area = p.id_area
          JOIN proveedores pr ON pr.id_proveedor = p.id_proveedor
          WHERE l.estado = 'activo'
          AND DATE(l.fecha_registro) = $1
          AND l.id_empleado = $2
          ORDER BY l.fecha_registro DESC";

$result = pg_query_params($conn, $query, [$fecha_hoy, $id_empleado]);

if (!$result) {
    echo json_encode([
        "success" => false,
        "message" => pg_last_error($conn)
    ]);
    exit;
}

$lotes = [];

while ($row = pg_fetch_assoc($result)) {
    $lotes[] = $row;
}

echo json_encode([
    "success" => true,
    "lotes" => $lotes
]);
?>