import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';

class OrdenesView extends StatelessWidget {
  const OrdenesView({super.key});

  @override
  Widget build(BuildContext context) {
    final Color primaryDark = const Color(0xFF002244);
    final Color bgLight = const Color(0xFFF4F7FA);
    final Color accentBlue = const Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // --- CABECERA OSCURA CON LOGO (CORREGIDA SIN STACK) ---
            Container(
              padding: const EdgeInsets.symmetric(
                vertical: 12.0,
                horizontal: 16.0,
              ),
              decoration: BoxDecoration(
                color: primaryDark,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.menu, color: Colors.white),
                    onPressed: () {},
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          height: 35,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.build_circle,
                                color: Colors.orange,
                                size: 28,
                              ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'MecXiHub',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () {},
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Text(
                            '3',
                            style: TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // --- CONTENIDO DESLIZABLE (BARRA DE BÚSQUEDA Y TARJETAS) ---
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TÍTULO DE LA VISTA Y BOTÓN NUEVA ORDEN
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Órdenes de trabajo',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF002244),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Administra y da seguimiento a todas las órdenes de tu taller.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          onPressed: () {},
                          icon: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 16,
                          ),
                          label: const Text(
                            'Nueva orden',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // BARRA DE BÚSQUEDA Y BOTÓN FILTROS
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.search,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    decoration: InputDecoration(
                                      hintText:
                                          'Buscar por cliente, vehículo, placa o folio...',
                                      hintStyle: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.tune, color: accentBlue, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                'Filtros',
                                style: TextStyle(
                                  color: accentBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // PESTAÑAS HORIZONTALES DE ESTADOS (FILTRO RÁPIDO)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatusTab(
                            'Todas',
                            '17',
                            primaryDark,
                            Colors.white,
                            Icons.list_alt,
                            true,
                          ),
                          _buildStatusTab(
                            'Pendientes',
                            '5',
                            Colors.orange,
                            Colors.orange.withValues(alpha: 0.1),
                            Icons.access_time,
                            false,
                          ),
                          _buildStatusTab(
                            'En rep.',
                            '12',
                            Colors.blue,
                            Colors.blue.withValues(alpha: 0.1),
                            Icons.build_outlined,
                            false,
                          ),
                          _buildStatusTab(
                            'Listas',
                            '0',
                            Colors.green,
                            Colors.green.withValues(alpha: 0.1),
                            Icons.check_circle_outline,
                            false,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatusTab(
                            'Canceladas',
                            '0',
                            Colors.grey,
                            Colors.grey.withValues(alpha: 0.1),
                            Icons.cancel_outlined,
                            false,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ORDENAMIENTO Y CANTIDAD TOTAL
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: const [
                              Text(
                                'Ordenar por: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Más recientes',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                size: 16,
                                color: Colors.black,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            const Text(
                              '17 órdenes',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.grid_view_rounded,
                              size: 18,
                              color: Colors.grey.shade600,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // --- TARJETAS DE TRABAJO ---
                    _buildOrderCard(
                      folio: '#MXH-2024-0017',
                      client: 'Carlos Ramírez',
                      car: 'Toyota Corolla 2020 • JKL-45-78',
                      tags: ['Frenos', 'Prioridad alta'],
                      tagColors: [Colors.orange.shade100, Colors.red.shade100],
                      textTagColors: [
                        Colors.orange.shade900,
                        Colors.red.shade900,
                      ],
                      status: 'En reparación',
                      statusColor: Colors.blue,
                      date: '20 may 2024 • 9:30 AM',
                      price: r'$3,850 MXN',
                      icon: Icons.assignment_outlined,
                    ),
                    _buildOrderCard(
                      folio: '#MXH-2024-0016',
                      client: 'María González',
                      car: 'Honda CR-V 2019 • ABC-12-34',
                      tags: ['Suspensión', 'Prioridad media'],
                      tagColors: [
                        Colors.orange.shade100,
                        Colors.amber.shade100,
                      ],
                      textTagColors: [
                        Colors.orange.shade900,
                        Colors.amber.shade900,
                      ],
                      status: 'Pendiente',
                      statusColor: Colors.orange,
                      date: '20 may 2024 • 11:15 AM',
                      price: r'$2,150 MXN',
                      icon: Icons.access_time,
                    ),
                    _buildOrderCard(
                      folio: '#MXH-2024-0015',
                      client: 'Juan Pérez',
                      car: 'Nissan Versa 2021 • XYZ-98-76',
                      tags: ['Afinación', 'Prioridad baja'],
                      tagColors: [Colors.blue.shade100, Colors.green.shade100],
                      textTagColors: [
                        Colors.blue.shade900,
                        Colors.green.shade900,
                      ],
                      status: 'En reparación',
                      statusColor: Colors.blue,
                      date: '19 may 2024 • 4:45 PM',
                      price: r'$1,250 MXN',
                      icon: Icons.build_outlined,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // --- BARRA DE NAVEGACIÓN
      bottomNavigationBar: const CustomBottomBar(currentIndex: 1),

    );
  }

  // --- WIDGETS AUXILIARES REUTILIZABLES ---

  Widget _buildStatusTab(
    String text,
    String count,
    Color mainColor,
    Color bgColor,
    IconData icon,
    bool isActive,
  ) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? mainColor : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: isActive ? Colors.white : mainColor),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.white : Colors.black,
                ),
              ),
              Text(
                count,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.white70 : Colors.black45,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard({
    required String folio,
    required String client,
    required String car,
    required List<String> tags,
    required List<Color> tagColors,
    required List<Color> textTagColors,
    required String status,
    required Color statusColor,
    required String date,
    required String price,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      folio,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF002244),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  client,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  car,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: List.generate(tags.length, (index) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tagColors[index],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tags[index],
                              style: TextStyle(
                                color: textTagColors[index],
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              date,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              size: 12,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              price,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
