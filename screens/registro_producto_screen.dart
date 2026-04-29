import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:flutter/services.dart' show rootBundle;

class RegistroProductoScreen extends StatefulWidget {
  final int idEmpleado;

  const RegistroProductoScreen({super.key, required this.idEmpleado});

  @override
  State<RegistroProductoScreen> createState() => _RegistroProductoScreenState();
}

class _RegistroProductoScreenState extends State<RegistroProductoScreen> {
  String codigo = "";
  String nombreProducto = "";
  String area = "";
  String proveedor = "";

  DateTime? fechaCaducidad;
  int cantidadLote = 0;
  int cantidadPreview = 0;

  final TextEditingController cantidadController = TextEditingController();
  final TextEditingController codigoManualController = TextEditingController();

  final String baseUrl = "http://10.209.163.239/sac_api/";

  List<Map<String, dynamic>> productosRegistrados = [];

  /// CONFIRMACIÓN DE SALIDA
  Future<bool> mostrarConfirmacionSalida() async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Confirmación"),
            content: const Text("¿Desea salir de este módulo?"),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text("Sí"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text("No"),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// BUSCAR PRODUCTO
  Future buscarProducto(String codigoBarras) async {
    var response = await http.post(
      Uri.parse("${baseUrl}buscar_producto.php"),
      body: {"codigo_barras": codigoBarras},
    );

    var data = json.decode(response.body);

    if (data["existe"]) {
      setState(() {
        codigo = codigoBarras;
        nombreProducto = data["nombre_producto"];
        area = data["area"] ?? "";
        proveedor = data["proveedor"] ?? "";
      });
    } else {
      mostrarMensaje("Producto no registrado", error: true);
      resetFormulario();
    }
  }

  /// BUSCAR MANUAL
  void buscarCodigoManual() {
    String codigoIngresado = codigoManualController.text.trim();

    if (codigoIngresado.isEmpty) {
      mostrarMensaje("Ingrese un código de barras", error: true);
      return;
    }

    buscarProducto(codigoIngresado);
  }

  /// OBTENER LOTE
  Future obtenerCantidadLote() async {
    if (codigo.isEmpty || fechaCaducidad == null) return;

    var response = await http.post(
      Uri.parse("${baseUrl}obtener_lote_actual.php"),
      body: {
        "codigo_barras": codigo,
        "fecha_caducidad": fechaCaducidad.toString().substring(0, 10),
      },
    );

    var data = json.decode(response.body);

    setState(() {
      cantidadLote = int.tryParse(data["cantidad"].toString()) ?? 0;
    });
  }

  /// REGISTRAR
  Future registrarProducto() async {
    if (codigo.isEmpty) {
      mostrarMensaje("Ingrese un producto", error: true);
      return;
    }

    if (fechaCaducidad == null) {
      mostrarMensaje("Seleccione fecha de caducidad", error: true);
      return;
    }

    DateTime hoy = DateTime.now();
    DateTime fechaMinima = hoy.add(const Duration(days: 30));

    if (fechaCaducidad!.isBefore(fechaMinima)) {
      mostrarMensaje(
        "La fecha debe ser mínimo 31 días mayor a hoy",
        error: true,
      );
      return;
    }

    int cantidad = cantidadController.text.isNotEmpty
        ? int.parse(cantidadController.text)
        : 1;

    var response = await http.post(
      Uri.parse("${baseUrl}registrar_lote.php"),
      body: {
        "codigo_barras": codigo,
        "fecha_caducidad": fechaCaducidad.toString().substring(0, 10),
        "cantidad": cantidad.toString(),
        "id_empleado": widget.idEmpleado.toString(),
      },
    );

    var data = json.decode(response.body);

    print("RESPUESTA BACKEND: ${response.body}");

    if (data["success"] == true) {
      mostrarMensaje(data["message"]);

      productosRegistrados.add({
        "nombre": nombreProducto,
        "area": area,
        "proveedor": proveedor,
        "cantidad": cantidad,
        "caducidad": fechaCaducidad.toString().substring(0, 10),
        "registro": DateTime.now().toString().substring(0, 19),
      });
    } else {
      mostrarMensaje(
        data["message"] ?? "Error al guardar en base de datos",
        error: true,
      );
      return;
    }

    cantidadController.clear();
    await obtenerCantidadLote();
    setState(() {
      cantidadPreview = 0;
    });
  }

  /// PDF
  Future generarPDF() async {
    try {
      final pdf = pw.Document();

      /// LOGO
      final logoBytes = await rootBundle.load("assets/logox24.png");
      final logo = pw.MemoryImage(logoBytes.buffer.asUint8List());

      /// PETICIÓN
      var response = await http.post(
        Uri.parse("${baseUrl}obtener_lotes.php"),
        body: {"id_empleado": widget.idEmpleado.toString()},
      );

      var data = json.decode(response.body);

      if (data["success"] != true) {
        mostrarMensaje("Error al obtener registros", error: true);
        return;
      }

      List lotes = data["lotes"];

      if (lotes.isEmpty) {
        mostrarMensaje("No hay registros del día", error: true);
        return;
      }

      /// TOTAL GENERAL
      int totalCantidad = 0;
      for (var l in lotes) {
        totalCantidad += int.tryParse(l["cantidad"].toString()) ?? 0;
      }

      pdf.addPage(
        pw.MultiPage(
          margin: const pw.EdgeInsets.all(30),
          build: (context) => [
            ///  HEADER
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(width: 2, color: PdfColors.orange),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Image(logo, width: 55),

                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        "REPORTE DE LOTES",
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.orange800,
                        ),
                      ),
                      pw.Text(
                        "Fecha: ${DateTime.now().toString().substring(0, 10)}",
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 22),

            ///  INFO GENERAL
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  "Lotes registrados: ${lotes.length}",
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),

            pw.SizedBox(height: 18),

            /// TABLA
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(1.5),
                5: const pw.FlexColumnWidth(2),
              },
              children: [
                /// HEADER TABLA
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.orange200,
                  ),
                  children:
                      [
                        "Producto",
                        "Área",
                        "Proveedor",
                        "Cant.",
                        "Caducidad",
                        "Registro",
                      ].map((e) {
                        return pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            e,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        );
                      }).toList(),
                ),

                /// FILAS
                ...lotes.map((l) {
                  return pw.TableRow(
                    children:
                        [
                          l["nombre"],
                          l["area"],
                          l["proveedor"],
                          l["cantidad"].toString(),
                          l["fecha_caducidad"],
                          l["fecha_registro"],
                        ].map((e) {
                          return pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              e.toString(),
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          );
                        }).toList(),
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 20),

            ///  TOTAL DESTACADO
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.orange50,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.orange300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    "TOTAL DE PRODUCTOS: $totalCantidad",
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.orange800,
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 30),

            ///  FOOTER
            pw.Center(
              child: pw.Text(
                "Sistema de Administración de Caducidades (SAC)",
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
              ),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      print("ERROR PDF: $e");
      mostrarMensaje("Error al generar PDF", error: true);
    }
  }

  /// RESET LIMPIO
  void resetFormulario() {
    setState(() {
      codigo = "";
      nombreProducto = "";
      area = "";
      proveedor = "";
      fechaCaducidad = null;
      cantidadController.clear();
      codigoManualController.clear();
      cantidadLote = 0;
    });
  }

  void mostrarMensaje(String mensaje, {bool error = false}) {
    final snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? Colors.red.shade400 : Colors.green.shade500,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(20),
      content: Row(
        children: [
          Icon(
            error ? Icons.error_outline : Icons.check_circle,
            color: Colors.white,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(mensaje, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  /// FECHA
  seleccionarFecha() async {
    DateTime? fecha = await showDatePicker(
      context: context,
      firstDate: DateTime.now().add(const Duration(days: 31)),
      lastDate: DateTime(2100),
    );

    if (fecha != null) {
      setState(() => fechaCaducidad = fecha);
      obtenerCantidadLote();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: mostrarConfirmacionSalida,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        body: Padding(
          padding: const EdgeInsets.all(25),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// IZQUIERDA - FORMULARIO
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// HEADER
                      Row(
                        children: const [
                          Icon(Icons.inventory_2, color: Color(0xFF2F4B7C)),
                          SizedBox(width: 10),
                          Text(
                            "Registro de lotes",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),

                      /// INPUT + BOTÓN
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: codigoManualController,
                              onSubmitted: (_) => buscarCodigoManual(),
                              decoration: InputDecoration(
                                hintText: "Código de barras",
                                prefixIcon: const Icon(Icons.search),
                                filled: true,
                                fillColor: const Color(0xFFF1F5F9),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            height: 55,
                            child: ElevatedButton(
                              onPressed: buscarCodigoManual,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFA726),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 25,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                "Buscar",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),

                      /// INFO PRODUCTO
                      if (nombreProducto.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFB7E1CD)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF2E7D32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nombreProducto,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text("Área: $area"),
                                    Text("Proveedor: $proveedor"),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 25),

                      /// BLOQUE DATOS
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Datos del lote",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 15),

                            /// FECHA
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: seleccionarFecha,
                                icon: const Icon(Icons.calendar_today),
                                label: Text(
                                  fechaCaducidad == null
                                      ? "Seleccionar fecha de caducidad"
                                      : fechaCaducidad.toString().substring(
                                          0,
                                          10,
                                        ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color.fromARGB(
                                    255,
                                    255,
                                    255,
                                    255,
                                  ),
                                  foregroundColor: const Color.fromARGB(
                                    255,
                                    231,
                                    144,
                                    37,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 15),

                            /// CANTIDAD
                            TextField(
                              controller: cantidadController,
                              keyboardType: TextInputType.number,
                              onChanged: (value) {
                                setState(() {
                                  cantidadPreview = int.tryParse(value) ?? 0;
                                });
                              },
                              decoration: InputDecoration(
                                labelText: "Cantidad (opcional)",
                                prefixIcon: const Icon(Icons.numbers),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      /// BOTÓN REGISTRAR
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: registrarProducto,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Ink(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFFF6F00), Color(0xFFFFA726)],
                              ),
                              borderRadius: BorderRadius.all(
                                Radius.circular(14),
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                "Registrar producto",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 25),

              /// DERECHA - RESUMEN DEL LOTE
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2F4B7C), Color(0xFF4F6D9A)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Resumen del lote",
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),

                          const SizedBox(height: 15),

                          // PRODUCTO
                          const SizedBox(height: 10),
                          const Text(
                            "Producto",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nombreProducto.isEmpty
                                ? "Sin producto"
                                : nombreProducto,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 14),
                          const Divider(color: Colors.white38),

                          // CADUCIDAD
                          const SizedBox(height: 10),
                          const Text(
                            "Caducidad",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            fechaCaducidad == null
                                ? "Sin fecha"
                                : fechaCaducidad.toString().substring(0, 10),
                            style: const TextStyle(color: Colors.white),
                          ),

                          const SizedBox(height: 14),
                          const Divider(color: Colors.white38),

                          // CANTIDAD
                          const SizedBox(height: 10),
                          const Text(
                            "Cantidad acumulada",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "${cantidadLote + cantidadPreview}",
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFFB74D),
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// BOTONES CENTRADOS
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 120,
                          height: 45,
                          child: ElevatedButton.icon(
                            onPressed: generarPDF,
                            icon: const Icon(Icons.picture_as_pdf, size: 18),
                            label: const Text("PDF"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFA726),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        SizedBox(
                          width: 120,
                          height: 45,
                          child: OutlinedButton.icon(
                            onPressed: resetFormulario,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text("Nuevo"),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFA726),
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Color.fromARGB(255, 255, 255, 255),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
