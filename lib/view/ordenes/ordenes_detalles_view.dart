import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class OrdenesDetallesView extends StatelessWidget {
  // 1. Parámetro obligatorio para recibir la orden seleccionada
  final Map<String, dynamic> orden;

  const OrdenesDetallesView({
    super.key,
    required this.orden,
  });

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);
    const Color bgLight = Color(0xFFF4F7FA);
    const Color accentBlue = Color(0xFF0066FF);

    // Mapeo seguro de datos con valores por defecto
    final String status = orden['status'] ?? 'Pendiente';
    final Color statusColor = orden['statusColor'] ?? Colors.orange;

    return Scaffold(
      backgroundColor: primaryDark,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: bgLight),
                child: Column(
                  children: [
                    // BANNER SUPERIOR CON BOTÓN DE REGRESAR
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 5.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context), // Pop seguro para no romper la navegación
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
                            // ENCABEZADO DE TÍTULO Y BADGE DE ESTADO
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
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Información completa de la orden de trabajo.',
                                        style: TextStyle(color: Colors.black54, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: statusColor.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(orden['icon'] ?? Icons.build, size: 12, color: statusColor),
                                            const SizedBox(width: 4),
                                            Text(
                                              status,
                                              style: TextStyle(
                                                color: statusColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        orden['dateStr'] ?? 'Fecha no disponible',
                                        style: const TextStyle(color: Colors.black45, fontSize: 9),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ),

                            // 1. TARJETA PRINCIPAL (FOLIO Y BADGES)
                            _buildOrderHeaderCard(statusColor),
                            const SizedBox(height: 14),

                            // 2. SECCIÓN: CLIENTE
                            _buildSectionHeader(Icons.person_outline, 'Cliente'),
                            _buildClienteCard(),
                            const SizedBox(height: 14),

                            // 3. SECCIÓN: VEHÍCULO
                            _buildSectionHeader(Icons.directions_car_filled_outlined, 'Vehículo'),
                            _buildVehiculoCard(),
                            const SizedBox(height: 14),

                            // 4. SECCIÓN: FALLA REPORTADA
                            _buildSectionHeader(Icons.chat_bubble_outline, 'Falla reportada por el cliente'),
                            _buildFallaCard(),
                            const SizedBox(height: 14),

                            // 5. SECCIÓN: EVIDENCIAS
                            _buildSectionHeader(Icons.camera_alt_outlined, 'Evidencias del cliente'),
                            _buildEvidenciasGaleria(),
                            const SizedBox(height: 14),

                            // 6. SECCIÓN: DIAGNÓSTICO E IA
                            _buildSectionHeader(Icons.assignment_outlined, 'Diagnóstico'),
                            _buildDiagnosticoIaCard(accentBlue),
                            const SizedBox(height: 14),

                            // 7. SECCIÓN: LÍNEA DE TIEMPO Y PROGRESO
                            _buildSectionHeader(Icons.analytics_outlined, 'Estado y progreso'),
                            _buildTimelineProgress(accentBlue, status),
                            const SizedBox(height: 14),

                            // 8. SECCIÓN: COSTOS
                            _buildSectionHeader(Icons.attach_money, 'Costos estimados'),
                            _buildCostosCard(),
                            const SizedBox(height: 14),
                          ],
                        ),
                      ),
                    ),

                    // BARRA DE ACCIONES FIJA INFERIOR
                    _buildBottomActionButtons(accentBlue, primaryDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 1),
    );
  }

  // --- WIDGETS Y COMPONENTES DINÁMICOS ---

  Widget _buildSectionHeader(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF002244)),
          const SizedBox(width: 6),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244)),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderHeaderCard(Color statusColor) {
    final List<String> tags = List<String>.from(orden['tags'] ?? []);
    final List<Color> tagColors = List<Color>.from(orden['tagColors'] ?? []);
    final List<Color> textTagColors = List<Color>.from(orden['textTagColors'] ?? []);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: statusColor.withValues(alpha: 0.1),
            child: Icon(orden['icon'] ?? Icons.assignment_outlined, color: statusColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orden['folio'] ?? '#MXH-0000',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                    Text(' ${orden['dateStr'] ?? ''}  ', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: List.generate(tags.length, (index) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: index < tagColors.length ? tagColors[index] : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tags[index],
                        style: TextStyle(
                          color: index < textTagColors.length ? textTagColors[index] : Colors.black87,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildClienteCard() {
    final String clientName = orden['client'] ?? 'Cliente sin nombre';
    final String initials = clientName.isNotEmpty
        ? clientName.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : 'CL';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.blue.shade50,
            child: Text(initials, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 14)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(clientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244))),
                const SizedBox(height: 2),
                Text(orden['cliente_telefono'] ?? 'Teléfono no registrado', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehiculoCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.directions_car, color: Colors.grey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orden['car'] ?? 'Vehículo no especificado',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF002244)),
                ),
                const SizedBox(height: 2),
                Text('Transmisión: ${orden['transmision'] ?? 'Estándar'}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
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
      child: Text(
        orden['falla_descripcion'] ?? 'Sin descripción de la falla registrada.',
        style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.4),
      ),
    );
  }

  Widget _buildEvidenciasGaleria() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        itemBuilder: (context, index) {
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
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
        color: const Color(0xFFFFF9E6),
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
                Text(
                  orden['diagnostico_ia'] ?? 'Análisis del sistema: Se sugiere inspección de rutina preventiva.',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF664D03), height: 1.4, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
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
                  label: const Text('Ver análisis de IA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTimelineProgress(Color accentBlue, String currentStatus) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTimelineNode(Icons.access_time, 'Pendiente', true, currentStatus == 'Pendiente', accentBlue),
          _buildTimelineNode(Icons.build_outlined, 'En rep.', currentStatus == 'En reparación' || currentStatus == 'Listo', currentStatus == 'En reparación', accentBlue),
          _buildTimelineNode(Icons.check_circle_outline, 'Listo', currentStatus == 'Listo', currentStatus == 'Listo', accentBlue),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(IconData icon, String label, bool isCompleted, bool isActive, Color accentBlue) {
    Color nodeColor = isActive ? accentBlue : (isCompleted ? Colors.green : Colors.grey.shade300);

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
    final double rawPrice = (orden['priceRaw'] as num?)?.toDouble() ?? 0.0;
    final String priceStr = orden['priceStr'] ?? '\$${rawPrice.toStringAsFixed(2)} MXN';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7EE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total estimado', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
              Text(priceStr, style: const TextStyle(fontSize: 16, color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionButtons(Color accentBlue, Color primaryDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          Expanded(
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
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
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