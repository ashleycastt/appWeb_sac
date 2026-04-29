import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'registro_producto_screen.dart';
import 'asignar_areas_screen.dart';
import 'productos_caducar_screen.dart';

class MenuScreen extends StatefulWidget {
  final String rol;
  final String usuario;
  final int idEmpleado;

  const MenuScreen({
    super.key,
    required this.rol,
    required this.usuario,
    required this.idEmpleado,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int selectedIndex = 0;
  Map<String, dynamic>? dashboardData;

  bool sidebarVisible = true;

  final String baseUrl = "http://10.209.163.239/sac_api/";

  @override
  void initState() {
    super.initState();
    cargarDashboard();
  }

  Future cargarDashboard() async {
    try {
      var res = await http.get(
        Uri.parse("${baseUrl}dashboard.php?id_empleado=${widget.idEmpleado}"),
      );

      var data = json.decode(res.body);

      setState(() {
        dashboardData = data;
      });
    } catch (e) {
      print("Error dashboard: $e");
    }
  }

  Widget getScreen() {
    switch (selectedIndex) {
      case 0:
        return dashboard();
      case 1:
        return RegistroProductoScreen(idEmpleado: widget.idEmpleado);
      case 2:
        return const AsignarAreasScreen();
      case 3:
        return ProductosCaducarScreen(idEmpleado: widget.idEmpleado);
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacementNamed(context, "/");
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEAF0F8),
        body: Row(
          children: [
            /// SIDEBAR
            if (sidebarVisible)
              Container(
                width: 220,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF21325A), Color(0xFF48638D)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(4, 0),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    /// BOTÓN OCULTAR
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(
                          Icons.menu_open,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: () {
                          setState(() {
                            sidebarVisible = false;
                          });
                        },
                      ),
                    ),

                    Image.asset('assets/logox24.png', width: 80),
                    const SizedBox(height: 30),

                    menuItem(Icons.dashboard, "Inicio", 0),

                    if (widget.rol == "lider" || widget.rol == "encargado")
                      menuItem(Icons.add_box, "Productos", 1),

                    if (widget.rol == "lider" || widget.rol == "encargado")
                      menuItem(Icons.inventory_2, "Áreas", 2),

                    if (widget.rol == "lider" ||
                        widget.rol == "encargado" ||
                        widget.rol == "colaborador")
                      menuItem(Icons.warning_amber_rounded, "Caducidades", 3),

                    const Spacer(),

                    /// LOGOUT
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            171,
                            201,
                            241,
                          ),
                          minimumSize: const Size(double.infinity, 45),
                        ),
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, "/");
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text("Salir"),
                      ),
                    ),
                  ],
                ),
              ),

            /// BOTÓN MOSTRAR SIDEBAR
            if (!sidebarVisible)
              Container(
                width: 50,
                color: const Color(0xFF21325A),
                child: IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                  onPressed: () {
                    setState(() {
                      sidebarVisible = true;
                    });
                  },
                ),
              ),

            /// CONTENIDO
            Expanded(
              child: Container(
                color: const Color(0xFFEAF0F8),
                padding: const EdgeInsets.all(25),
                child: getScreen(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// DASHBOARD

  Widget dashboard() {
    if (dashboardData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        /// 🔥 HEADER MODERNO
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF21325A), Color(0xFF48638D)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.dashboard, color: Colors.white, size: 30),
              const SizedBox(width: 12),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SizedBox(height: 4),
                  Text(
                    "Resumen general del sistema",
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 120),

        /// TARJETAS
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 2,
                children: [
                  infoCard(
                    "Por caducar",
                    "${dashboardData!["caducar"]}",
                    Icons.warning_amber_rounded,
                    Colors.orange,
                  ),
                  infoCard(
                    "Registrados hoy",
                    "${dashboardData!["registrados_hoy"]}",
                    Icons.inventory,
                    Colors.blue,
                  ),
                  infoCard(
                    "Área actual",
                    dashboardData!["area_actual"],
                    Icons.place,
                    Colors.green,
                  ),
                  infoCard(
                    "Retirados hoy",
                    "${dashboardData!["retirados"]}",
                    Icons.check_circle,
                    Colors.redAccent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// TARJETAS
  Widget infoCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(title, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ],
      ),
    );
  }

  /// SIDEBAR ITEM
  Widget menuItem(IconData icon, String text, int index) {
    final selected = selectedIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });

        if (index == 0) {
          cargarDashboard();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected ? Colors.white.withOpacity(0.2) : Colors.transparent,
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
