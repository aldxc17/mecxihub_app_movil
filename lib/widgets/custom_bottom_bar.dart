import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/asistente_ia/asistente_ia_view.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart';
import 'package:mecxihub_app_movil/view/estadisticas/estadisticas_view.dart';
import 'package:mecxihub_app_movil/view/ordenes/ordenes_view.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;

  const CustomBottomBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      height:
          80, // Altura expandida para acomodar con comodidad los elementos accesibles[cite: 3]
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
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // 🏠 1. DASHBOARD / HOME
              Expanded(
                child: _buildNavItem(
                  context,
                  Icons.home,
                  'Dashboard',
                  currentIndex == 0,
                  () {
                    if (Navigator.canPop(context)) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    } else if (currentIndex != 0) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const DashboardView(tallerId: 'taller_01'),
                        ),
                        (route) => false,
                      );
                    }
                  },
                ),
              ),

              // 📅 2. ÓRDENES
              Expanded(
                child: _buildNavItem(
                  context,
                  Icons.calendar_month,
                  'Órdenes',
                  currentIndex == 1,
                  () {
                    if (currentIndex != 1 || Navigator.canPop(context)) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OrdenesView(),
                        ),
                        (route) => false,
                      );
                    }
                  },
                ),
              ),

              // 📊 3. ESTADÍSTICAS
              Expanded(
                child: _buildNavItem(
                  context,
                  Icons.bar_chart,
                  'Estadísticas',
                  currentIndex == 3,
                  () {
                    if (currentIndex != 3 || Navigator.canPop(context)) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EstadisticasView(),
                        ),
                        (route) => false,
                      );
                    }
                  },
                ),
              ),

              // 🤖 4. ASISTENTE IA
              Expanded(
                child: _buildNavItem(
                  context,
                  Icons.smart_toy_outlined,
                  'Asistente IA',
                  currentIndex == 4,
                  () {
                    if (currentIndex != 4 || Navigator.canPop(context)) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AsistenteIAView(),
                        ),
                        (route) => false,
                      );
                    }
                  },
                ),
              ),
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
    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: 48,
          ), // 👈 Forzamos un área interactiva mínima de 48dp para cumplir con la accesibilidad
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive ? const Color(0xFF0066FF) : Colors.black45,
                size: 24, // Tamaño optimizado para visibilidad[cite: 3]
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize:
                      14, // Subido a 14 sp para cumplir con los estándares de accesibilidad[cite: 3]
                  color: isActive ? const Color(0xFF0066FF) : Colors.black54,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
