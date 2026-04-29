<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}
include 'conexion.php';

$id_empleado = $_GET['id_empleado'];

// Productos por caducar
$queryCaducar = "
SELECT COUNT(*) FROM lotes_productos l
JOIN productos p ON l.codigo_barras = p.codigo_barras
JOIN areas a ON p.id_area = a.id_area
JOIN asignaciones_areas aa ON aa.id_area = a.id_area
WHERE aa.id_empleado = '$id_empleado'
AND CURRENT_DATE BETWEEN aa.fecha_inicio AND aa.fecha_fin
AND (l.fecha_caducidad - CURRENT_DATE) < 90
AND l.estado != 'retirado'
";

$caducar = pg_fetch_result(pg_query($conn, $queryCaducar), 0, 0);

// Registrados actual
$queryHoy = "
SELECT COUNT(*) FROM lotes_productos
WHERE id_empleado = '$id_empleado'
AND DATE(fecha_registro) = CURRENT_DATE
";

$hoy = pg_fetch_result(pg_query($conn, $queryHoy), 0, 0);

// Área actual
$queryArea = "
SELECT a.nombre_area
FROM asignaciones_areas aa
JOIN areas a ON aa.id_area = a.id_area
WHERE aa.id_empleado = '$id_empleado'
AND CURRENT_DATE BETWEEN aa.fecha_inicio AND aa.fecha_fin
LIMIT 1
";

$resArea = pg_query($conn, $queryArea);
$area = ($row = pg_fetch_assoc($resArea)) ? $row['nombre_area'] : "Sin asignar";

// Retirados
$queryRetirados = "
SELECT COUNT(*) FROM historial_retiros
WHERE id_empleado = '$id_empleado'
AND DATE(fecha_retiro) = CURRENT_DATE
";

$retirados = pg_fetch_result(pg_query($conn, $queryRetirados), 0, 0);

echo json_encode([
    "caducar" => intval($caducar),
    "registrados_hoy" => intval($hoy),
    "area_actual" => $area,
    "retirados" => intval($retirados)
]);