import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/asistente_ia/asistente_ia_view.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart';
import 'package:mecxihub_app_movil/view/estadisticas/estadisticas_view.dart';
import 'package:mecxihub_app_movil/view/ordenes/ordenes_view.dart';
//import 'package:mecxihub_app_movil/view/vehiculos/vehiculos_view.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;

  const CustomBottomBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 98,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 40.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              _buildNavItem(
                context,
                Icons.home,
                'Dashboard',
                currentIndex == 0,
                () {
                  if (currentIndex != 0) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DashboardView(tallerId: 'taller_01',),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 38),
              _buildNavItem(
                context,
                Icons.calendar_month,
                'Órdenes',
                currentIndex == 1,
                () {
                  if (currentIndex != 1) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const OrdenesView(),
                      ),
                    );
                  }
                },
              ),

              // const SizedBox(width: 31),
              // _buildNavItem(
              //   context,
              //   Icons.directions_car,
              //   'Vehículos',
              //   currentIndex == 2,
              //   () {
              //     if (currentIndex != 2) {
              //       Navigator.pushReplacement(
              //         context,
              //         MaterialPageRoute(
              //           builder: (context) => const VehiculosView(),
              //         ),
              //       );
              //     }
              //   },
              // ),
              const SizedBox(width: 38),
              _buildNavItem(
                context,
                Icons.bar_chart,
                'Estadísticas',
                currentIndex == 3,
                () {
                  if (currentIndex != 3) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EstadisticasView(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 38),
              _buildNavItem(
                context,
                Icons.smart_toy_outlined,
                'Asistente IA',
                currentIndex == 4,
                () {
                  if (currentIndex != 4) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AsistenteIAView(),
                      ),
                    );
                  }
                },
              ),
              // const SizedBox(width: 31),
              // _buildNavItem(
              //   context,
              //   Icons.settings,
              //   'Ajustes',
              //   currentIndex == 5,
              //   () {},
              // ),
              // const SizedBox(width: 31),
              // _buildNavItem(
              //   context,
              //   Icons.person,
              //   'Perfil',
              //   currentIndex == 6,
              //   () {},
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? Colors.blue : Colors.black38, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? Colors.blue : Colors.black38,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
