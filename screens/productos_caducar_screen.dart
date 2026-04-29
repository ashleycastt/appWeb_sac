import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:flutter/services.dart' show rootBundle;

class ProductosCaducarScreen extends StatefulWidget {
  final int idEmpleado;

  const ProductosCaducarScreen({super.key, required this.idEmpleado});

  @override
  State<ProductosCaducarScreen> createState() => _ProductosCaducarScreenState();
}

// --- CONFIGURACIÓN DE COLORES UX ---
class AppColors {
  static const Color primary = Color(0xFF2F4B7C);
  static const Color primaryDark = Color(0xFF1E3254);
  static const Color background = Color(0xFFF4F6FA);
  static const Color accent = Color(0xFFFF7A00);

  // Estados: Fondo pastel para legibilidad + Texto oscuro para contraste
  static const Color caducadoBg = Color(0xFFFFEBEE);
  static const Color caducadoText = Color(0xFFC62828);

  static const Color proximoBg = Color(0xFFFFF3E0);
  static const Color proximoText = Color(0xFFE65100);

  static const Color normalBg = Color(0xFFE8F5E9);
  static const Color normalText = Color(0xFF2E7D32);

  static const Color todosBg = Color(0xFFECEFF1);
  static const Color todosText = Color(0xFF455A64);
}

class _ProductosCaducarScreenState extends State<ProductosCaducarScreen> {
  final String baseUrl = "http://10.209.163.239/sac_api/";

  List productos = [];
  List productosFiltrados = [];

  String filtroEstado = "TODOS";
  String busqueda = "";

  DateTime? fechaInicio;
  DateTime? fechaFin;
  final TextEditingController buscadorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  // ================= LÓGICA DE DATOS =================

  Future cargarProductos() async {
    try {
      var res = await http.get(
        Uri.parse(
          "${baseUrl}obtener_productos_area.php?id_empleado=${widget.idEmpleado}",
        ),
      );
      if (res.statusCode == 200) {
        setState(() {
          productos = json.decode(res.body);
          aplicarFiltros();
        });
      }
    } catch (e) {
      _snack("Error de conexión", error: true);
    }
  }

  void aplicarFiltros() {
    setState(() {
      productosFiltrados = productos.where((p) {
        int dias = diasRestantes(p["fecha_caducidad"]);
        String estado = getEstado(dias);
        DateTime fecha = DateTime.parse(p["fecha_caducidad"]);

        // Búsqueda
        String texto = busqueda.trim().toLowerCase();
        bool coincideBusqueda = true;
        if (texto.isNotEmpty) {
          String nombre = (p["nombre_producto"] ?? "").toString().toLowerCase();
          String codigo = (p["codigo_barras"] ?? "").toString().trim();
          coincideBusqueda = RegExp(r'^\d+$').hasMatch(texto)
              ? codigo.contains(texto)
              : nombre.contains(texto);
        }

        // Estado y Fechas
        bool coincideEstado = filtroEstado == "TODOS" || estado == filtroEstado;
        bool coincideFecha = true;
        if (fechaInicio != null) {
          coincideFecha =
              fecha.isAfter(fechaInicio!) ||
              fecha.isAtSameMomentAs(fechaInicio!);
        }
        if (fechaFin != null && coincideFecha) {
          coincideFecha =
              fecha.isBefore(fechaFin!) || fecha.isAtSameMomentAs(fechaFin!);
        }

        return coincideBusqueda && coincideEstado && coincideFecha;
      }).toList();
    });
  }

  void mostrarDetalle(Map p) {
    int dias = diasRestantes(p["fecha_caducidad"]);
    String estado = getEstado(dias);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        bool loading = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Center(
                child: Container(
                  width: 380,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // TÍTULO
                      Row(
                        children: [
                          const Icon(
                            Icons.inventory_2,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p["nombre_producto"],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // INFO
                      _infoDetalle("Caduca", p["fecha_caducidad"]),
                      _infoDetalle("Cantidad", p["cantidad"].toString()),
                      _infoDetalle("Estado", estado),

                      const SizedBox(height: 20),

                      // BOTÓN MEJORADO
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: loading
                              ? null
                              : () async {
                                  setModalState(() => loading = true);

                                  await retirarProducto(p);

                                  setModalState(() => loading = false);
                                  Navigator.pop(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.caducadoText,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 3,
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
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white, // 🔥 clave
                                    letterSpacing: 1,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // CANCELAR
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Cancelar",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ================= PDF =================

  Future generarPDF() async {
    try {
      final pdf = pw.Document();

      /// LOGO
      final logoBytes = await rootBundle.load("assets/logox24.png");
      final logo = pw.MemoryImage(logoBytes.buffer.asUint8List());

      /// PETICIÓN (GET como tu PHP)
      var response = await http.get(
        Uri.parse(
          "${baseUrl}obtener_historial_retiros.php?id_empleado=${widget.idEmpleado}",
        ),
      );

      if (response.statusCode != 200) {
        _snack("Error de conexión con el servidor", error: true);
        return;
      }

      List data = json.decode(response.body);

      if (data.isEmpty) {
        _snack("No hay retiros registrados", error: true);
        return;
      }

      /// TOTAL
      int total = data.length;

      pdf.addPage(
        pw.MultiPage(
          margin: const pw.EdgeInsets.all(30),
          build: (context) => [
            /// HEADER
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(width: 2, color: PdfColors.red),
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
                        "REPORTE DE RETIROS",
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red800,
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

            pw.SizedBox(height: 20),

            /// INFO
            pw.Text(
              "Total de lotes retirados: $total",
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),

            pw.SizedBox(height: 15),

            /// TABLA
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.5),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.5),
                4: const pw.FlexColumnWidth(1.5),
              },
              children: [
                /// HEADER
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.red200),
                  children:
                      [
                        "Producto",
                        "Área",
                        "Cantidad",
                        "Caducidad",
                        "Fecha de retiro",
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
                ...data.map((r) {
                  return pw.TableRow(
                    children:
                        [
                          r["nombre_producto"],
                          r["nombre_area"],
                          r["cantidad"].toString(),
                          r["fecha_caducidad"],
                          r["fecha_retiro"],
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

            pw.SizedBox(height: 25),

            /// FOOTER
            pw.Center(
              child: pw.Text(
                "Sistema SAC - Control de caducidades",
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
              ),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      print("ERROR PDF: $e");
      _snack("Error al generar PDF", error: true);
    }
  }

  // ================= HELPERS =================

  int diasRestantes(String fecha) =>
      DateTime.parse(fecha).difference(DateTime.now()).inDays;

  String getEstado(int dias) {
    if (dias <= 2) return "CADUCADO";
    if (dias < 90) return "PRÓXIMO";
    return "NORMAL";
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? AppColors.caducadoText : AppColors.normalText,
        behavior: SnackBarBehavior.floating,
        content: Text(msg),
      ),
    );
  }

  Future retirarProducto(Map producto) async {
    try {
      var res = await http.post(
        Uri.parse("${baseUrl}retirar_producto.php"),
        body: {
          "id_lote": producto["id_lote"].toString(),
          "id_empleado": widget.idEmpleado.toString(),
        },
      );

      var data = json.decode(res.body);

      if (data["success"] == true) {
        _snack("Producto retirado correctamente");
        cargarProductos(); // refresca
      } else {
        _snack("Error al retirar producto", error: true);
      }
    } catch (e) {
      _snack("Error de conexión", error: true);
    }
  }

  // ================= UI COMPONENTS =================

  Widget _header() {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30),
            bottomRight: Radius.circular(30),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
                const SizedBox(width: 5),
                const Text(
                  " Control de caducidades",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${productosFiltrados.length} productos encontrados",
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            // Buscador
            Container(
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: buscadorController,
                onChanged: (v) {
                  busqueda = v;
                  aplicarFiltros();
                },
                decoration: InputDecoration(
                  hintText: "Nombre del producto o código de barras...",
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),

            const SizedBox(height: 10),
            // Filtros de fecha + reset
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        _dateIconBtn(
                          fechaInicio == null
                              ? "Inicio"
                              : fechaInicio.toString().substring(5, 10),
                          Icons.calendar_today_outlined,
                          () async {
                            DateTime? p = await _showPicker(fechaInicio);
                            if (p != null) {
                              setState(() {
                                fechaInicio = p;
                                aplicarFiltros();
                              });
                            }
                          },
                        ),
                        Container(width: 1, height: 18, color: Colors.white12),
                        _dateIconBtn(
                          fechaFin == null
                              ? "Fin"
                              : fechaFin.toString().substring(5, 10),
                          Icons.event_available,
                          () async {
                            DateTime? p = await _showPicker(fechaFin);
                            if (p != null) {
                              setState(() {
                                fechaFin = p;
                                aplicarFiltros();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  backgroundColor: Colors.white12,
                  radius: 18,
                  child: IconButton(
                    onPressed: () {
                      setState(() {
                        fechaInicio = null;
                        fechaFin = null;
                        filtroEstado = "TODOS";
                        buscadorController.clear();
                        busqueda = "";
                      });
                      aplicarFiltros();
                    },
                    icon: const Icon(
                      Icons.filter_alt_off_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateIconBtn(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: Colors.white54),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<DateTime?> _showPicker(DateTime? initial) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
  }

  Widget _selectorEstados() {
    return Container(
      height: 55,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: ["TODOS", "CADUCADO", "PRÓXIMO", "NORMAL"].map((estado) {
          bool isSelected = filtroEstado == estado;
          Color colorTxt = isSelected ? Colors.white : _getTextColor(estado);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(estado),
              selected: isSelected,
              onSelected: (v) {
                setState(() {
                  filtroEstado = estado;
                  aplicarFiltros();
                });
              },
              selectedColor: _getTextColor(estado),
              backgroundColor: _getBgColor(estado),
              labelStyle: TextStyle(
                color: colorTxt,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _getTextColor(String e) {
    if (e == "CADUCADO") return AppColors.caducadoText;
    if (e == "PRÓXIMO") return const Color.fromARGB(255, 242, 109, 38);
    if (e == "NORMAL") return AppColors.normalText;
    return AppColors.todosText;
  }

  Color _getBgColor(String e) {
    if (e == "CADUCADO") return AppColors.caducadoBg;
    if (e == "PRÓXIMO") return AppColors.proximoBg;
    if (e == "NORMAL") return AppColors.normalBg;
    return AppColors.todosBg;
  }

  Widget _cardProducto(var p) {
    int dias = diasRestantes(p["fecha_caducidad"]);
    String estado = getEstado(dias);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border(
          left: BorderSide(color: _getTextColor(estado), width: 6),
        ),
      ),
      child: InkWell(
        onTap: () async {
          if (dias >= 90) {
            _snack("El producto aún es válido");
            return;
          }
          mostrarDetalle(p);
        },
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    p["nombre_producto"],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _getBgColor(estado),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    estado,
                    style: TextStyle(
                      color: _getTextColor(estado),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Expira: ${p["fecha_caducidad"]}",
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      "Stock: ${p["cantidad"]}",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Text(
                  dias <= 0 ? "¡VENCIDO!" : "$dias días",
                  style: TextStyle(
                    color: _getTextColor(estado),
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: generarPDF,
        backgroundColor: const Color.fromARGB(255, 243, 171, 103),
        label: const Text(
          "REPORTE PDF",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        icon: const Icon(Icons.picture_as_pdf, size: 20),
      ),
      body: Column(
        children: [
          _header(),
          _selectorEstados(),
          Expanded(
            child: productosFiltrados.isEmpty
                ? const Center(
                    child: Text(
                      "Sin resultados",
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: productosFiltrados.length,
                    itemBuilder: (_, i) => _cardProducto(productosFiltrados[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _infoDetalle(String label, String value) {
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
