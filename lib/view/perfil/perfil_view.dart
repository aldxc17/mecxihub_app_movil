import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class PerfilView extends StatelessWidget {
  const PerfilView({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);
    const Color bgLight = Color(0xFFF4F7FA);
    const Color accentBlue = Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: primaryDark, // Fondo superior oscuro continuo
      drawer: const CustomDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            
            // TÍTULO DE LA VISTA
            
            const SizedBox(height: 8),

            // CONTENEDOR BLANCO PRINCIPAL DESLIZABLE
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Perfil del taller',
                                  style: TextStyle(color: Color.fromARGB(255, 0, 0, 0), fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Administra la información de tu taller.',
                                  style: TextStyle(color: Color.fromARGB(179, 0, 0, 0), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // CARD PRINCIPAL DEL TALLER (FOTO Y LOGÍSTICA CORTA)
                        _buildMainTallerCard(accentBlue, primaryDark),
                        const SizedBox(height: 14),

                        // SECCIÓN: INFORMACIÓN DEL TALLER
                        _buildInfoTallerCard(accentBlue, primaryDark),
                        const SizedBox(height: 14),

                        // SECCIÓN: EQUIPO DE TRABAJO
                        _buildEquipoCard(accentBlue, primaryDark),
                        const SizedBox(height: 14),

                        // SECCIÓN: PLAN Y SUSCRIPCIÓN
                        _buildPlanCard(accentBlue),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 5), // Activamos el ícono de Perfil
    );
  }

  // --- TARJETA PRINCIPAL DEL TALLER ---
  Widget _buildMainTallerCard(Color accentBlue, Color primaryDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagen del taller con botón flotante de cámara
          Stack(
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront, size: 45, color: Colors.blueGrey),
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.camera_alt, size: 12, color: primaryDark),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          // Detalles textuales
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Taller MecxiHub', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF002244))),
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, color: Colors.blue, size: 16),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: const [
                    Icon(Icons.star, color: Colors.amber, size: 14),
                    Text(' 4.7', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    Text(' (124 reseñas)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 6),
                _buildMiniDetailRow(Icons.location_on_outlined, 'Av. Taller Mecánico #123, Col. Centro...'),
                _buildMiniDetailRow(Icons.phone_outlined, '33 1234 5678'),
                _buildMiniDetailRow(Icons.email_outlined, 'taller@mecxihub.com'),
              ],
            ),
          ),
          // Botón Editar Perfil
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {},
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 12, color: accentBlue),
                const SizedBox(width: 2),
                Text('Editar', style: TextStyle(fontSize: 10, color: primaryDark, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniDetailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Icon(icon, size: 12, color: Colors.grey),
          const SizedBox(width: 4),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 10, color: Colors.black54), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  // --- SECCIÓN: INFORMACIÓN COMPLETA DEL TALLER ---
  Widget _buildInfoTallerCard(Color accentBlue, Color primaryDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  SizedBox(height: 20),
                  Icon(Icons.business, color: Color(0xFF002244), size: 16),
                  SizedBox(width: 6),
                  Text('Información del taller', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
                ],
              ),
            ],
          ),
          SizedBox(height: 6),
          _buildInfoRowItem(Icons.badge_outlined, 'Nombre del taller', 'Taller MexciHub'),
          _buildInfoRowItem(Icons.description_outlined, 'Descripción', 'Especialistas en diagnóstico y reparación automotriz. Más de 10 años de experiencia.'),
          
          // Especialidades con Badges
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bolt, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                const SizedBox(width: 100, child: Text('Especialidades', style: TextStyle(fontSize: 11, color: Colors.black54))),
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _buildChip('Frenos'),
                      _buildChip('Suspensión'),
                      _buildChip('Motor'),
                      _buildChip('Diagnóstico'),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 14, color: Color.fromARGB(255, 158, 158, 158)),
              ],
            ),
          ),
          
          _buildInfoRowItem(Icons.access_time, 'Horario de atención', 'Lunes a Viernes 8:00 AM - 7:00 PM\nSábado 8:00 AM - 2:00 PM', hasArrow: true),
          _buildInfoRowItem(Icons.handyman_outlined, 'Servicios que ofreces', 'Ver todos (12)', hasArrow: true, colorValue: accentBlue),
        ],
      ),
    );
  }

  Widget _buildInfoRowItem(IconData icon, String label, String value, {bool hasArrow = false, Color? colorValue}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 8),
          SizedBox(width: 100, child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54))),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colorValue ?? const Color(0xFF002244)),
            ),
          ),
          if (hasArrow) const Icon(Icons.chevron_right, size: 14, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: const Color(0xFFF4F7FA), borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: const TextStyle(fontSize: 9, color: Colors.black87, fontWeight: FontWeight.w500)),
    );
  }

  // --- SECCIÓN: EQUIPO DE TRABAJO ---
  Widget _buildEquipoCard(Color accentBlue, Color primaryDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.people_outlined, color: Color(0xFF002244), size: 16),
                  SizedBox(width: 6),
                  Text('Equipo de trabajo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,    // Espacio horizontal entre los avatares
            runSpacing: 16, // Espacio vertical cuando salten a la siguiente fila
            alignment: WrapAlignment.start, // Los alinea al inicio
            children: [
              SizedBox(width: 75, child: _buildMiembroAvatar('Juan Pérez', 'Administrador', true)),
              SizedBox(width: 75, child: _buildMiembroAvatar('Luis Martínez', 'Mecánico', false)),
              SizedBox(width: 75, child: _buildMiembroAvatar('Pedro Gómez', 'Mecánico', false)),
              
              // Botón Agregar Mecánico (también con ancho fijo)
              SizedBox(
                width: 75,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFFE8F0FE),
                      child: Icon(Icons.add, color: accentBlue, size: 20),
                    ),
                    const SizedBox(height: 6),
                    const Text('Agregar', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold), maxLines: 1),
                    const Text('mecánico', style: TextStyle(fontSize: 9, color: Colors.grey), maxLines: 1),
                  ],
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMiembroAvatar(String nombre, String rol, bool isAdmin) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: Colors.grey.shade200,
          child: const Icon(Icons.person, color: Colors.grey),
        ),
        const SizedBox(height: 6),
        Text(nombre, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold), maxLines: 1),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: isAdmin ? const Color(0xFFE8F0FE) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            rol,
            style: TextStyle(fontSize: 8, color: isAdmin ? Colors.blue : Colors.grey, fontWeight: FontWeight.bold),
          ),
        )
      ],
    );
  }

  // --- SECCIÓN: PLAN Y SUSCRIPCIÓN ---
  Widget _buildPlanCard(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.workspace_premium_outlined, color: Colors.amber, size: 16),
              SizedBox(width: 6),
              Text('Plan y suscripción', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Plan Premium', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.purple)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(6)),
                        child: const Text('Activo', style: TextStyle(color: Colors.purple, fontSize: 8, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text('Vence el 15 de junio de 2025', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {},
                child: Row(
                  children: [
                    Icon(Icons.card_membership_outlined, size: 14, color: accentBlue),
                    const SizedBox(width: 4),
                    const Text('Administrar suscripción', style: TextStyle(fontSize: 10, color: Color(0xFF002244), fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          )
        ],
      ),
    );
  }


}