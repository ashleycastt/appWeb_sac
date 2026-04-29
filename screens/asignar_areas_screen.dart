import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AsignarAreasScreen extends StatefulWidget {
  const AsignarAreasScreen({super.key});

  @override
  State<AsignarAreasScreen> createState() => _AsignarAreasScreenState();
}

class _AsignarAreasScreenState extends State<AsignarAreasScreen> {
  final String baseUrl = "http://10.209.163.239/sac_api/";

  List empleados = [];
  List areas = [];
  List asignaciones = [];

  int? empleadoSeleccionado;
  int? areaSeleccionada;

  int? filtroEmpleado;
  int? filtroArea;

  DateTime? fechaInicio;
  DateTime? fechaFin;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future cargarDatos({int? empleado, int? area}) async {
    var emp = await http.get(Uri.parse("${baseUrl}obtener_empleados.php"));
    var ar = await http.get(Uri.parse("${baseUrl}obtener_areas.php"));
    var asig = await http.get(
      Uri.parse(
        "${baseUrl}obtener_asignaciones.php?id_empleado=${empleado ?? ''}&id_area=${area ?? ''}",
      ),
    );

    setState(() {
      empleados = json.decode(emp.body);
      areas = json.decode(ar.body);
      asignaciones = json.decode(asig.body);
    });
  }

  Future guardarAsignacion() async {
    if (empleadoSeleccionado == null ||
        areaSeleccionada == null ||
        fechaInicio == null ||
        fechaFin == null) {
      _snack("Complete todos los campos", error: true);
      return;
    }

    if (fechaFin!.isBefore(fechaInicio!)) {
      _snack("La fecha fin no puede ser menor", error: true);
      return;
    }

    var res = await http.post(
      Uri.parse("${baseUrl}asignar_area.php"),
      body: {
        "id_empleado": empleadoSeleccionado.toString(),
        "id_area": areaSeleccionada.toString(),
        "fecha_inicio": fechaInicio.toString().substring(0, 10),
        "fecha_fin": fechaFin.toString().substring(0, 10),
      },
    );

    var data = json.decode(res.body);

    if (data["success"] == true) {
      _snack(data["message"]); //  éxito (verde)
    } else {
      _snack(data["message"], error: true); // error (rojo)
    }

    cargarDatos();
  }

  Future eliminar(int id) async {
    await http.post(
      Uri.parse("${baseUrl}eliminar_asignacion.php"),
      body: {"id_asignacion": id.toString()},
    );

    _snack("Asignación eliminada");
    cargarDatos();
  }

  void _snack(String msg, {bool error = false}) {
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
          Expanded(child: Text(msg, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  InputDecoration inputStyle(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF2F4B7C)),
      filled: true,
      fillColor: const Color(0xFFF4F7FC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget button(String text, IconData icon, Color color, VoidCallback onTap) {
    return SizedBox(
      height: 52, // misma altura que los inputs
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(text),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14), // igual que inputs
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Future<bool> _confirmarSalidaModal() async {
    return await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Confirmación de salida"),
            content: const Text("¿Desea abandonar esta sección?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("No"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Sí"),
              ),
            ],
          ),
        ) ??
        false;
  }

  void abrirModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => WillPopScope(
        onWillPop: _confirmarSalidaModal,
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                padding: const EdgeInsets.all(25),
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.add_circle, color: Color(0xFFFF7A00)),
                            SizedBox(width: 10),
                            Text(
                              "Nueva asignación",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () async {
                            if (await _confirmarSalidaModal()) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    DropdownButtonFormField(
                      isExpanded: true,
                      decoration: inputStyle("Empleado", Icons.person),
                      items: empleados.map<DropdownMenuItem>((e) {
                        return DropdownMenuItem(
                          value: int.parse(e["id_empleado"].toString()),
                          child: Text(
                            e["usuario"],
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (v) => empleadoSeleccionado = v,
                    ),

                    const SizedBox(height: 15),

                    DropdownButtonFormField(
                      isExpanded: true,
                      decoration: inputStyle("Área", Icons.apartment),
                      items: areas.map<DropdownMenuItem>((a) {
                        return DropdownMenuItem(
                          value: int.parse(a["id_area"].toString()),
                          child: Text(
                            a["nombre_area"],
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (v) => areaSeleccionada = v,
                    ),

                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: button(
                            fechaInicio == null
                                ? "Inicio"
                                : fechaInicio.toString().substring(0, 10),
                            Icons.date_range,
                            const Color(0xFF2F4B7C),
                            () async {
                              var fecha = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime.now(),
                                lastDate: DateTime(2100),
                              );
                              if (fecha != null) {
                                setModalState(() => fechaInicio = fecha);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: button(
                            fechaFin == null
                                ? "Fin"
                                : fechaFin.toString().substring(0, 10),
                            Icons.event,
                            const Color(0xFF2F4B7C),
                            () async {
                              var fecha = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: fechaInicio ?? DateTime.now(),
                                lastDate: DateTime(2100),
                              );
                              if (fecha != null) {
                                setModalState(() => fechaFin = fecha);
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    button(
                      "Guardar",
                      Icons.save,
                      const Color(0xFFFF7A00),
                      guardarAsignacion,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF1FB),
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4A6FA5), Color(0xFF6B8DD6)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: 200,
                          child: DropdownButtonFormField(
                            isExpanded: true,
                            value: filtroEmpleado, //  FIX
                            decoration: inputStyle("Empleado", Icons.person),
                            items: empleados.map<DropdownMenuItem>((e) {
                              return DropdownMenuItem(
                                value: int.parse(e["id_empleado"].toString()),
                                child: Text(
                                  e["usuario"],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (v) =>
                                setState(() => filtroEmpleado = v),
                          ),
                        ),
                        SizedBox(
                          width: 200,
                          child: DropdownButtonFormField(
                            isExpanded: true,
                            value: filtroArea, // FIX
                            decoration: inputStyle("Área", Icons.apartment),
                            items: areas.map<DropdownMenuItem>((a) {
                              return DropdownMenuItem(
                                value: int.parse(a["id_area"].toString()),
                                child: Text(
                                  a["nombre_area"],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (v) => setState(() => filtroArea = v),
                          ),
                        ),
                        button(
                          "Filtrar",
                          Icons.search,
                          const Color(0xFFFF7A00),
                          () {
                            cargarDatos(
                              empleado: filtroEmpleado,
                              area: filtroArea,
                            );
                          },
                        ),
                        button(
                          "Limpiar",
                          Icons.refresh,
                          const Color(0xFFFF7A00),
                          () {
                            setState(() {
                              filtroEmpleado = null;
                              filtroArea = null;
                            });
                            cargarDatos();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  button(
                    "Nueva asignación",
                    Icons.add,
                    const Color(0xFFFF7A00),
                    abrirModal,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Empleado",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              "Área",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              "Inicio",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              "Fin",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          SizedBox(width: 40),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Expanded(
                      child: asignaciones.isEmpty
                          ? const Center(
                              child: Text(
                                "No hay datos",
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              itemCount: asignaciones.length,
                              itemBuilder: (_, i) {
                                var a = asignaciones[i];
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: i % 2 == 0
                                        ? Colors.white
                                        : const Color(0xFFF5F7FB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text(a["usuario"])),
                                      Expanded(child: Text(a["nombre_area"])),
                                      Expanded(child: Text(a["fecha_inicio"])),
                                      Expanded(child: Text(a["fecha_fin"])),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            eliminar(a["id_asignacion"]),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
