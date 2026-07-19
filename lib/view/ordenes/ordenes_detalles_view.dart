import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/ordenes/ordenes_view.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class OrdenesDetallesView extends StatelessWidget {
  const OrdenesDetallesView({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);
    const Color bgLight = Color(0xFFF4F7FA);
    const Color accentBlue = Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: primaryDark,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Reutilizamos el encabezado global (si tiene la opción de leading automático o botón de volver)
            const CustomHeader(),
            

            // --- CONTENEDOR BLANCO PRINCIPAL DESLIZABLE ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: bgLight,
                ),
                child: ClipRRect(
                  // borderRadius: const BorderRadius.only(
                  //   topLeft: Radius.circular(28),
                  //   topRight: Radius.circular(28),
                  // ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal:15.0, vertical: 5.0 ),
                        child: Row(
                          mainAxisAlignment:MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const OrdenesView())
                                  );
                              },
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 5.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'Detalle de orden',
                                          style: TextStyle(color: Color.fromARGB(255, 0, 0, 0), fontSize: 22, fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Información completa de la orden de trabajo.',
                                          style: TextStyle(color: Color.fromARGB(179, 0, 0, 0), fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.green.shade200),
                                          ),
                                          child: Row(
                                            children: const [
                                              Icon(Icons.build, size: 12, color: Colors.green),
                                              SizedBox(width: 4),
                                              Text('En reparación', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text('Actualizado: Hoy, 9:30 AM', style: TextStyle(color: Colors.white60, fontSize: 9)),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                              // 1. CARD CARDINAL: NÚMERO DE ORDEN E INFO BASE
                              _buildOrderHeaderCard(),
                              const SizedBox(height: 14),

                              // 2. SECCIÓN: CLIENTE
                              _buildSectionHeader(Icons.person_outline, 'Cliente'),
                              _buildClienteCard(accentBlue),
                              const SizedBox(height: 14),

                              // 3. SECCIÓN: VEHÍCULO
                              _buildSectionHeader(Icons.directions_car_filled_outlined, 'Vehículo'),
                              _buildVehiculoCard(accentBlue),
                              const SizedBox(height: 14),

                              // 4. SECCIÓN: FALLA REPORTADA
                              _buildSectionHeader(Icons.chat_bubble_outline, 'Falla reportada por el cliente'),
                              _buildFallaCard(),
                              const SizedBox(height: 14),

                              // 5. SECCIÓN: EVIDENCIAS CON GALERÍA HORIZONTAL
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildSectionHeader(Icons.camera_alt_outlined, 'Evidencias del cliente'),
                                  // TextButton(
                                  //   onPressed: () {},
                                  //   //child: Text('Ver todas (4)', style: TextStyle(fontSize: 11, color: accentBlue, fontWeight: FontWeight.bold)),
                                  // )
                                ],
                              ),
                              _buildEvidenciasGaleria(),
                              const SizedBox(height: 14),

                              // 6. SECCIÓN: DIAGNÓSTICO E INTEGRACIÓN IA
                              _buildSectionHeader(Icons.assignment_outlined, 'Diagnóstico'),
                              _buildDiagnosticoIaCard(accentBlue),
                              const SizedBox(height: 14),

                              // 7. SECCIÓN: ESTADO Y PROGRESO (LÍNEA DE TIEMPO)
                              _buildSectionHeader(Icons.analytics_outlined, 'Estado y progreso'),
                              _buildTimelineProgress(accentBlue),
                              const SizedBox(height: 14),

                              // 8. SECCIÓN: COSTOS ESTIMADOS
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildSectionHeader(Icons.attach_money, 'Costos estimados'),
                                  // TextButton(
                                  //   onPressed: () {},
                                  //   child: Text('Ver desglose', style: TextStyle(fontSize: 11, color: accentBlue, fontWeight: FontWeight.bold)),
                                  // )
                                ],
                              ),
                              _buildCostosCard(),
                              const SizedBox(height: 14),

                              // 9. SECCIÓN: NOTAS INTERNAS
                              // _buildSectionHeader(Icons.description_outlined, 'Notas internas'),
                              // _buildNotasCard(accentBlue),
                              // const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                      
                      // --- BARRA INFERIOR DE ACCIONES FIJAS ---
                      _buildBottomActionButtons(accentBlue, primaryDark),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
       bottomNavigationBar: const CustomBottomBar(currentIndex: 1),
    );
  }

  // --- COMPONENTES VISUALES ---

  Widget _buildSectionHeader(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF002244)),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
        ],
      ),
    );
  }

  Widget _buildOrderHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFE8F0FE),
            child: const Icon(Icons.assignment_outlined, color: Colors.blue, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('#MXH-2024-0017', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244))),
                const SizedBox(height: 4),
                Row(
                  children: const [
                    Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                    Text(' 20 may 2024 • 9:30 AM  ', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Icon(Icons.person_outline, size: 12, color: Colors.grey),
                    Text(' Creada por: Admin', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    _buildMiniBadge('Frenos', Colors.orange),
                    _buildMiniBadge('Prioridad alta', Colors.red),
                    _buildMiniBadge('En reparación', Colors.blue),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildClienteCard(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.blue.shade50,
            child: const Text('CR', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 14)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Carlos Ramírez', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
                SizedBox(height: 2),
                Text('33 1234 5678', style: TextStyle(fontSize: 11, color: Colors.grey)),
                Text('carlos.ramirez@email.com', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            onPressed: () {},
            child: Text('Ver perfil', style: TextStyle(fontSize: 10, color: accentBlue, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildVehiculoCard(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.directions_car, color: Colors.grey), // Cambiar por logo de marca si aplica
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Toyota Corolla 2020', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
                SizedBox(height: 2),
                Text('Placas: JKL-45-78', style: TextStyle(fontSize: 11, color: Colors.grey)),
                Text('VIN: 2T1BURHE0LC123456', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            onPressed: () {},
            child: Text('Ver historial', style: TextStyle(fontSize: 10, color: accentBlue, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildFallaCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: const Border(left: BorderSide(color: Colors.blue, width: 4)),
      ),
      child: const Text(
        'Al frenar escucha un chirrido fuerte y el pedal se siente un poco más duro de lo normal.',
        style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.4),
      ),
    );
  }

  Widget _buildEvidenciasGaleria() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        itemBuilder: (context, index) {
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
              // Aquí irían las imágenes reales
            ),
            child: const Icon(Icons.image, color: Colors.white60),
          );
        },
      ),
    );
  }

  Widget _buildDiagnosticoIaCard(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E6), // Color crema/amarillo suave del mockup
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Desgaste considerable en pastillas de freno delanteras.\nSe recomienda cambio de pastillas y revisión de discos.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF664D03), height: 1.4, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
                // Botón distintivo del Asistente IA
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: accentBlue,
                    elevation: 0,
                    side: BorderSide(color: accentBlue.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  onPressed: () {},
                  icon: const Icon(Icons.auto_awesome_outlined, size: 12),
                  label: const Text('ver con IA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTimelineProgress(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTimelineNode(Icons.build_circle_outlined, 'Pendiente', true, true, accentBlue),
          _buildTimelineNode(Icons.directions_car_filled_outlined, 'En reparación', true, false, accentBlue),
          _buildTimelineNode(Icons.assignment_turned_in_outlined, 'En revisión', false, false, accentBlue),
          _buildTimelineNode(Icons.check_circle_outline, 'Listo para entregar', false, false, accentBlue),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(IconData icon, String label, bool isCompleted, bool isActive, Color accentBlue) {
    Color nodeColor = isCompleted ? accentBlue : Colors.grey.shade300;
    return Column(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: nodeColor.withValues(alpha: 0.1),
          child: Icon(icon, size: 16, color: nodeColor),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.normal,
            color: isActive ? accentBlue : const Color(0xFF002244),
          ),
        )
      ],
    );
  }

  Widget _buildCostosCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7EE), // Verde suave
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Total estimado', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
              Text('Refacciones:', style: TextStyle(fontSize: 11, color: Colors.black54)),
              Text('\$2,450 MXN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF002244))),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('\$3,850 MXN', style: TextStyle(fontSize: 18, color: Colors.green, fontWeight: FontWeight.bold)),
              Text('Mano de obra:', style: TextStyle(fontSize: 11, color: Colors.black54)),
              Text('\$1,400 MXN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF002244))),
            ],
          ),
        ],
      ),
    );
  }

  // Widget _buildNotasCard(Color accentBlue) {
  //   return Container(
  //     padding: const EdgeInsets.all(12),
  //     decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
  //     child: Row(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Expanded(
  //           child: const Text(
  //             'El cliente aceptó el presupuesto. Esperando refacciones.',
  //             style: TextStyle(fontSize: 11, color: Colors.black87, height: 1.4),
  //           ),
  //         ),
  //         const SizedBox(width: 8),
  //         OutlinedButton(
  //           style: OutlinedButton.styleFrom(
  //             side: BorderSide(color: Colors.grey.shade300),
  //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  //             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  //           ),
  //           onPressed: () {},
  //           child: Text('Editar nota', style: TextStyle(fontSize: 10, color: accentBlue, fontWeight: FontWeight.bold)),
  //         )
  //       ],
  //     ),
  //   );
  // }

  Widget _buildBottomActionButtons(Color accentBlue, Color primaryDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: () {},
              icon: const Icon(Icons.assignment_turned_in_outlined, size: 16),
              label: const Text('Actualizar Estatus', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 8),
          // Botón Marcar como listo
          Expanded(
            flex: 3,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: () {},
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Editar Orden', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}