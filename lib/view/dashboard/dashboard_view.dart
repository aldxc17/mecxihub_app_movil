import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/asistente_ia/asistente_ia_view.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class DashboardView extends StatefulWidget {
  final String tallerId; 
  const DashboardView({super.key, this.tallerId = 'taller_01'});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  // Estado para controlar la expansión de la lista de reseñas
  bool _showAllReviews = false;

  // Lista simulada de reseñas recibidas
  final List<Map<String, dynamic>> _reviewsList = [
    {
      'nombre': 'Carlos Ramírez',
      'fecha': 'Hoy',
      'estrellas': 5,
      'comentario':
          'Excelente servicio, muy profesionales y rápidos. 100% recomendados.',
    },
    {
      'nombre': 'María López',
      'fecha': 'Hoy',
      'estrellas': 5,
      'comentario':
          'Muy buena atención al cliente. Dejaron mi motor como nuevo.',
    },
    {
      'nombre': 'Jorge Hernández',
      'fecha': 'Hoy',
      'estrellas': 4,
      'comentario': 'Buen trabajo en la suspensión. Todo a tiempo.',
    },
    {
      'nombre': 'Ana Martínez',
      'fecha': 'Hace 4 días',
      'estrellas': 5,
      'comentario':
          'El presupuesto con la IA fue bastante acertado. Gran innovación.',
    },
    {
      'nombre': 'Roberto Gómez',
      'fecha': 'Hace 5 días',
      'estrellas': 5,
      'comentario': 'Servicio transparente y de excelente calidad.',
    },
    {
      'nombre': 'Lucía Morales',
      'fecha': 'Hace 1 semana',
      'estrellas': 4,
      'comentario': 'Atención rápida para el cambio de balatas.',
    },
    // --- RESEÑAS ADICIONALES (Ocultas inicialmente) ---
    {
      'nombre': 'Fernando Ruiz',
      'fecha': 'Hace 1 semana',
      'estrellas': 5,
      'comentario': 'Taller limpio y entrega puntual de la unidad.',
    },
    {
      'nombre': 'Patricia Castro',
      'fecha': 'Hace 2 semanas',
      'estrellas': 5,
      'comentario': 'Resolvemos todos los detalles mecánicos en un solo lugar.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final Color bgLight = const Color(0xFFF4F7FA);
    final Color accentBlue = const Color(0xFF0066FF);

    // Si _showAllReviews es true muestra todas, si no, toma máximo 6
    final List<Map<String, dynamic>> todayReviews = _reviewsList.where((
      review,
    ) {
      final fecha = review['fecha'].toString().toLowerCase();
      return fecha.contains('hoy');
    }).toList();
    final List<Map<String, dynamic>> displayedReviews = _showAllReviews
        ? _reviewsList
        : todayReviews.take(6).toList();

    return Scaffold(
      backgroundColor: bgLight,
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const CustomHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¡Bienvenido!',
                      style: TextStyle(
                        fontFamily: 'Verdana',
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // --- CUADRÍCULA DE TARJETAS DE MÉTRICAS (GRID) ---
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        _buildMetricCard(
                          icon: Icons.assignment_outlined,
                          iconColor: Colors.blue,
                          title: 'Órdenes activas',
                          value: '12',
                          subtitle: 'En reparación',
                          bgIcon: Icons.directions_car_filled_outlined,
                        ),
                        _buildMetricCard(
                          icon: Icons.access_time,
                          iconColor: Colors.orange,
                          title: 'Pendientes',
                          value: '5',
                          subtitle: 'Por iniciar',
                          bgIcon: Icons.build_outlined,
                        ),
                        _buildMetricCard(
                          icon: Icons.directions_car,
                          iconColor: Colors.green,
                          title: 'Vehículos atendidos',
                          value: '18',
                          subtitle: 'Hoy',
                          bgIcon: Icons.directions_car_outlined,
                        ),
                        _buildMetricCard(
                          icon: Icons.monetization_on_outlined,
                          iconColor: Colors.amber,
                          title: 'Ingresos del día',
                          value: r'$12,450',
                          subtitle: 'MXN\n▲ 18% vs ayer',
                          subtitleColor: Colors.green,
                          bgIcon: Icons.bar_chart,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // --- BANNER ASISTENTE IA ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF002A54), Color(0xFF004488)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: SizedBox(
                              width: 70,
                              height: 70,
                              child: Image.asset(
                                'assets/images/ai_bot.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.psychology,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Asistente IA ✨',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'En línea',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Tu asistente inteligente está listo para ayudarte con diagnósticos, estimaciones y más.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accentBlue,
                                    minimumSize: const Size(
                                      double.infinity,
                                      40,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const AsistenteIAView(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.chat_bubble_outline,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Abrir Asistente IA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- SECCIÓN: ÓRDENES POR ESTADO ---
                    _buildSectionHeader(
                      'Órdenes por estado',
                      showButton: false,
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              const SizedBox(width: 90, height: 90),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Text(
                                    '17',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'Total',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              children: [
                                _buildStatusRow(
                                  Colors.blue,
                                  'En reparación',
                                  '12',
                                  '71%',
                                ),
                                _buildStatusRow(
                                  Colors.orange,
                                  'Pendientes',
                                  '5',
                                  '29%',
                                ),
                                _buildStatusRow(
                                  Colors.green,
                                  'Listas para entregar',
                                  '0',
                                  '0%',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- SECCIÓN: RESEÑAS RECIENTES (INTERACTIVA) ---
                    _buildSectionHeader(
                      'Reseñas recientes',
                      showButton: true,
                      buttonText: _showAllReviews ? 'Ver menos' : 'Ver todas',
                      onTap: () {
                        setState(() {
                          _showAllReviews = !_showAllReviews;
                        });
                      },
                    ),

                    // Renderizado dinámico de la lista de reseñas
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayedReviews.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final review = displayedReviews[index];
                        return _buildReviewCard(
                          nombre: review['nombre'],
                          fecha: review['fecha'],
                          estrellas: review['estrellas'],
                          comentario: review['comentario'],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 0),
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildReviewCard({
    required String nombre,
    required String fecha,
    required int estrellas,
    required String comentario,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Colors.grey,
                child: Icon(Icons.person, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          Icons.star,
                          color: i < estrellas
                              ? Colors.amber
                              : Colors.grey.shade300,
                          size: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                fecha,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comentario,
            style: const TextStyle(color: Colors.black87, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
    Color? subtitleColor,
    required IconData bgIcon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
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
      child: Stack(
        children: [
          Positioned(
            bottom: -10,
            right: -10,
            child: Icon(
              bgIcon,
              size: 64,
              color: iconColor.withValues(alpha: 0.05),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: subtitleColor ?? Colors.black38,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    bool showButton = false,
    String buttonText = 'Ver todas',
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF002244),
            ),
          ),
          if (showButton)
            GestureDetector(
              onTap: onTap,
              child: Row(
                children: [
                  Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(
                    _showAllReviews
                        ? Icons.keyboard_arrow_up
                        : Icons.chevron_right,
                    color: Colors.blue,
                    size: 16,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(
    Color color,
    String label,
    String count,
    String percentage,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black),
            ),
          ),
          Text(
            count,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              percentage,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
