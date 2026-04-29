import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DetalleProductoScreen extends StatefulWidget {
  final Map producto;
  final int idEmpleado;

  const DetalleProductoScreen({
    super.key,
    required this.producto,
    required this.idEmpleado,
  });

  @override
  State<DetalleProductoScreen> createState() => _DetalleProductoScreenState();
}

class _DetalleProductoScreenState extends State<DetalleProductoScreen> {
  final String baseUrl = "http://10.209.163.239/sac_api/";
  bool loading = false;

  Future retirar() async {
    setState(() => loading = true);

    try {
      var res = await http.post(
        Uri.parse("${baseUrl}retirar_producto.php"),
        body: {
          "id_lote": widget.producto["id_lote"].toString(),
          "id_empleado": widget.idEmpleado.toString(),
        },
      );

      var data = json.decode(res.body);

      if (data["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Producto retirado correctamente"),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      } else {
        throw Exception("Error en backend");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error de conexión o servidor"),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => loading = false);
  }

  void confirmar() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Confirmar retiro"),
        content: const Text("¿Deseas marcar este producto como retirado?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              retirar();
            },
            child: const Text("Sí, retirar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.producto;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      // 🔷 HEADER estilo consistente
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF2F4B7C),
        title: const Text("Detalle del producto"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // 🧾 Card principal
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p["nombre_producto"],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),

                  _info("Fecha de caducidad", p["fecha_caducidad"]),
                  _info("Cantidad disponible", p["cantidad"].toString()),
                ],
              ),
            ),

            const Spacer(),

            // 🔴 BOTÓN
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : confirmar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        "MARCAR COMO RETIRADO",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            "$label: ",
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
