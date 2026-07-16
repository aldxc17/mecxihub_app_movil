import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class NotificacionesView extends StatelessWidget {
  const NotificacionesView({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);
    const Color bgLight = Color(0xFFF4F7FA);
    const Color accentBlue = Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: primaryDark,
      drawer: const CustomDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            
            // --- TÍTULO DE LA VISTA Y BOTÓN FILTRAR ---
            
            const SizedBox(height: 8),

            // --- CUERPO BLANCO DESLIZABLE ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: bgLight,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  child: Column(
                    children: [
                      // 1. BARRA HORIZONTAL DE FILTROS CORTOS (CATEGORÍAS)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Notificaciones',
                                    style: TextStyle(color: Color.fromARGB(255, 0, 0, 0), fontSize: 22, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Mantente al día con lo que sucede en tu taller.',
                                    style: TextStyle(color: Color.fromARGB(179, 0, 0, 0), fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white.withValues(alpha: 0.1),
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              ),
                              onPressed: () {},
                              icon: const Icon(Icons.filter_list, size: 14, color: Colors.white),
                              label: const Text('Filtrar', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      _buildFilterCategories(accentBlue),

                      // 2. LISTADO DE NOTIFICACIONES AGRUPADAS
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Hoy'),
                              _buildNotificationItem(
                                icon: Icons.calendar_today,
                                iconColor: Colors.blue,
                                title: 'Nueva orden asignada',
                                description: 'Nueva orden #MXH-2024-0018 asignada.\nToyota RAV4 2019 • Juan López',
                                time: '9:30 AM',
                                tag: 'Órdenes',
                                tagColor: Colors.blue,
                                isUnread: true,
                              ),
                              _buildNotificationItem(
                                icon: Icons.check_circle_outline,
                                iconColor: Colors.green,
                                title: 'Presupuesto aprobado',
                                description: 'Carlos Ramírez aprobó el presupuesto de la orden #MXH-2024-0017.',
                                time: '9:15 AM',
                                tag: 'Clientes',
                                tagColor: Colors.green,
                                isUnread: true,
                              ),
                              _buildNotificationItem(
                                icon: Icons.directions_car_filled_outlined,
                                iconColor: Colors.orange,
                                title: 'Vehículo listo para entrega',
                                description: 'Honda Civic 2021 está listo para entrega.\nOrden #MXH-2024-0015',
                                time: '8:45 AM',
                                tag: 'Órdenes',
                                tagColor: Colors.orange,
                                isUnread: true,
                              ),
                              _buildNotificationItem(
                                icon: Icons.edit_calendar_outlined,
                                iconColor: Colors.purple,
                                title: 'Recordatorio de cita',
                                description: 'Tienes 2 citas programadas para hoy.\nRevisa tu agenda.',
                                time: '8:00 AM',
                                tag: 'Sistema',
                                tagColor: Colors.purple,
                                isUnread: false,
                              ),

                              _buildSectionTitle('Ayer'),
                              _buildNotificationItem(
                                icon: Icons.inventory_2_outlined,
                                iconColor: Colors.blueGrey,
                                title: 'Refacción disponible',
                                description: 'Las pastillas de freno para Toyota Corolla 2020 ya están disponibles en inventario.',
                                time: '5:30 PM',
                                tag: 'Sistema',
                                tagColor: Colors.blueGrey,
                                isUnread: false,
                              ),
                              _buildNotificationItem(
                                icon: Icons.auto_awesome_outlined,
                                iconColor: Colors.indigo,
                                title: 'Análisis IA completado',
                                description: 'El análisis de la orden #MXH-2024-0016 está listo. Revisa las recomendaciones.',
                                time: '4:20 PM',
                                tag: 'IA',
                                tagColor: Colors.indigo,
                                isUnread: true,
                              ),
                              _buildNotificationItem(
                                icon: Icons.access_time,
                                iconColor: Colors.deepOrange,
                                title: 'Pago recibido',
                                description: 'Pago recibido de \$3,850 MXN por la orden #MXH-2024-0014.',
                                time: '3:10 PM',
                                tag: 'Clientes',
                                tagColor: Colors.deepOrange,
                                isUnread: false,
                              ),

                              _buildSectionTitle('Este mes'),
                              _buildNotificationItem(
                                icon: Icons.campaign_outlined,
                                iconColor: Colors.teal,
                                title: 'Nueva funcionalidad',
                                description: 'Hemos agregado nuevas mejoras en el Asistente IA. ¡Pruébalas!',
                                time: '18 may 2024',
                                tag: 'Sistema',
                                tagColor: Colors.teal,
                                isUnread: false,
                              ),
                              SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 0),
    );
  }

  // --- WIDGETS DE SOPORTE INTERNO ---

  Widget _buildFilterCategories(Color accentBlue) {
    return Container(
      height: 55,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _buildFilterChip('Todas', '12', true, accentBlue),
            _buildFilterChip('Órdenes', '5', false, accentBlue),
            _buildFilterChip('Clientes', '2', false, accentBlue),
            _buildFilterChip('Sistema', '3', false, accentBlue),
            _buildFilterChip('IA', '2', false, accentBlue),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String title, String count, bool isSelected, Color accentBlue) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? accentBlue : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 2,
            offset: const Offset(0, 1),
          )
        ],
      ),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : Colors.black54,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: isSelected ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Color(0xFF002244),
        ),
      ),
    );
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String time,
    required String tag,
    required Color tagColor,
    required bool isUnread,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icono con fondo atenuado suave
          CircleAvatar(
            radius: 18,
            backgroundColor: iconColor.withValues(alpha: 0.1),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          
          // Contenido principal
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF002244),
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(fontSize: 9, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11, color: Colors.black54, height: 1.3),
                ),
                const SizedBox(height: 6),
                // Badge de Categoría Inferior
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: tagColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: tagColor,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Punto indicador de no leído
          if (isUnread)
            Padding(
              padding: const EdgeInsets.only(left: 8.0, top: 4.0),
              child: CircleAvatar(
                radius: 4,
                backgroundColor: const Color(0xFF0066FF),
              ),
            ),
        ],
      ),
    );
  }
}