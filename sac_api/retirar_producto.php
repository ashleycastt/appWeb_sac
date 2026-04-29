<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    exit(0);
}

include 'conexion.php';

$id_lote = $_POST['id_lote'];
$id_empleado = $_POST['id_empleado'];

pg_query($conn, "BEGIN");

// 1. ACTUALIZAR ESTADO
$update = pg_query($conn, "
    UPDATE lotes_productos
    SET estado = 'retirado'
    WHERE id_lote = $id_lote
");

// 2. INSERTAR HISTORIAL
$insert = pg_query($conn, "
    INSERT INTO historial_retiros (id_lote, id_empleado, fecha_retiro)
    VALUES ($id_lote, $id_empleado, NOW())
");

if ($update && $insert) {
    pg_query($conn, "COMMIT");
    echo json_encode(["success" => true]);
} else {
    pg_query($conn, "ROLLBACK");
    echo json_encode([
        "success" => false,
        "error" => pg_last_error($conn)
    ]);
}
?>