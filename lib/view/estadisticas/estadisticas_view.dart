import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';

class EstadisticasView extends StatelessWidget {
  const EstadisticasView({super.key});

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
            // --- CABECERA OSCURA CON LOGO (MecXiHub) ---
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

            // --- CONTENIDO SCROLLABLE ---
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TITULO DE VISTA Y DROPDOWN DE FILTRO DE MES
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Estadísticas del taller',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF002244),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Resumen del rendimiento de tu taller.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: const [
                              Icon(
                                Icons.calendar_today,
                                size: 14,
                                color: Colors.black,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Mayo 2024',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Icon(Icons.arrow_drop_down, size: 16),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // GRID DE MINITARJETAS TOP MÈTRICAS
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                      childAspectRatio: 0.72,
                      children: [
                        _buildTopMetricCard(
                          'Ingresos del mes',
                          r'$125,450',
                          '▲ 18%',
                          Colors.blue,
                          Icons.monetization_on_outlined,
                        ),
                        _buildTopMetricCard(
                          'Órdenes compl.',
                          '86',
                          '▲ 22%',
                          Colors.green,
                          Icons.assignment_turned_in_outlined,
                        ),
                        _buildTopMetricCard(
                          'Vehículos atend.',
                          '92',
                          '▲ 15%',
                          Colors.orange,
                          Icons.directions_car_filled_outlined,
                        ),
                        _buildTopMetricCard(
                          'Clientes atend.',
                          '78',
                          '▲ 10%',
                          Colors.purple,
                          Icons.people_outline,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // TARJETA DE INGRESOS MENSUALES (GRÁFICA DE BARRAS CUSTOM)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.bar_chart,
                                    color: accentBlue,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Ingresos mensuales',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFF002244),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: const [
                                    Text(
                                      'Este año',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Icon(Icons.arrow_drop_down, size: 14),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Estructura de la Gráfica de Barras
                          SizedBox(
                            height: 160,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _buildBarChartItem('Ene', 75, false),
                                _buildBarChartItem('Feb', 90, false),
                                _buildBarChartItem('Mar', 105, false),
                                _buildBarChartItem('Abr', 100, false),
                                _buildBarChartItem(
                                  'May',
                                  125,
                                  true,
                                  labelBadge: r'$125,450',
                                ), // Barra activa resaltada
                                _buildBarChartItem('Jun', 100, false),
                                _buildBarChartItem('Jul', 80, false),
                                _buildBarChartItem('Ago', 95, false),
                                _buildBarChartItem('Sep', 110, false),
                                _buildBarChartItem('Oct', 80, false),
                                _buildBarChartItem('Nov', 108, false),
                                _buildBarChartItem('Dic', 102, false),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // DOS COLUMNAS EN ROW: ÓRDENES POR ESTADO Y SERVICIOS MÁS REALIZADOS
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Izquierda: Órdenes por estado (Gráfico de dona simplificado)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            height: 210,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Órdenes por estado',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Color(0xFF002244),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Center(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 75,
                                        height: 75,
                                        child: CircularProgressIndicator(
                                          value: 0.67,
                                          strokeWidth: 8,
                                          backgroundColor: Colors.grey.shade200,
                                          color: accentBlue,
                                        ),
                                      ),
                                      Column(
                                        children: const [
                                          Text(
                                            '128',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'Total',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      _buildMiniStatusRow(
                                        Colors.blue,
                                        'Completadas',
                                        '86 (67%)',
                                      ),
                                      _buildMiniStatusRow(
                                        Colors.orange,
                                        'En reparación',
                                        '28 (22%)',
                                      ),
                                      _buildMiniStatusRow(
                                        Colors.green,
                                        'Pendientes',
                                        '10 (8%)',
                                      ),
                                      _buildMiniStatusRow(
                                        Colors.grey,
                                        'Canceladas',
                                        '4 (2%)',
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Derecha: Servicios más realizados (Barras Horizontales)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            height: 210,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Servicios más realizados',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Color(0xFF002244),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildHorizontalProgressBar(
                                        'Frenos',
                                        0.85,
                                        '32 (25%)',
                                        Colors.blue,
                                      ),
                                      _buildHorizontalProgressBar(
                                        'Afinación',
                                        0.65,
                                        '24 (19%)',
                                        Colors.blue,
                                      ),
                                      _buildHorizontalProgressBar(
                                        'Suspensión',
                                        0.45,
                                        '18 (14%)',
                                        Colors.blue,
                                      ),
                                      _buildHorizontalProgressBar(
                                        'Cambio aceite',
                                        0.40,
                                        '16 (12%)',
                                        Colors.blue,
                                      ),
                                      _buildHorizontalProgressBar(
                                        'Diagnóstico',
                                        0.30,
                                        '12 (9%)',
                                        Colors.blue,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // DOS COLUMNAS EN ROW ABAJO: FALLAS MÁS FRECUENTES Y CALIFICACIÓN PROMEDIO
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Izquierda: Fallas más frecuentes
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            height: 230,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Fallas más frecuentes',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Color(0xFF002244),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildFallaRow(
                                        Icons.build_circle_outlined,
                                        'Frenos desgastados',
                                        '28 (23%)',
                                        Colors.purple,
                                      ),
                                      _buildFallaRow(
                                        Icons.handyman_outlined,
                                        'Suspensión dañada',
                                        '21 (17%)',
                                        Colors.purple,
                                      ),
                                      _buildFallaRow(
                                        Icons.electric_bolt_outlined,
                                        'Fallas eléctricas',
                                        '15 (12%)',
                                        Colors.purple,
                                      ),
                                      _buildFallaRow(
                                        Icons.thermostat_outlined,
                                        'Sobrecalentamiento',
                                        '12 (10%)',
                                        Colors.purple,
                                      ),
                                      _buildFallaRow(
                                        Icons.settings_suggest_outlined,
                                        'Embrague',
                                        '9 (7%)',
                                        Colors.purple,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Derecha: Calificación promedio del taller
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            height: 230,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Calificación promedio',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Color(0xFF002244),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text(
                                      '4.7',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF002244),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: List.generate(
                                            5,
                                            (i) => const Icon(
                                              Icons.star,
                                              color: Colors.amber,
                                              size: 11,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          'En base a 124 reseñas',
                                          style: TextStyle(
                                            fontSize: 8,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Excelente',
                                        style: TextStyle(
                                          color: Colors.green,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                // Barras de estrellas (5 a 1)
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildRatingBar('5 ★', 0.74, '92 (74%)'),
                                      _buildRatingBar('4 ★', 0.18, '22 (18%)'),
                                      _buildRatingBar('3 ★', 0.05, '6 (5%)'),
                                      _buildRatingBar('2 ★', 0.02, '2 (2%)'),
                                      _buildRatingBar('1 ★', 0.02, '2 (2%)'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // --- BANNER CONSULTA CON IA ---
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF002A54), Color(0xFF004488)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: SizedBox(
                                width:
                                    75, // Forzamos un tamaño cuadrado para el contenedor
                                height:
                                    75, // Forzamos un tamaño cuadrado para el contenedor // Opcional: un fondo sutil si la imagen tiene transparencias
                                child: Image.asset(
                                  'assets/images/ai_bot.png',
                                  fit: BoxFit
                                      .contain, // Mantiene la imagen completa sin recortar nada
                                ),
                              ),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Asistente IA ✨',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color.fromARGB(255, 255, 255, 255),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tu asistente puede ayudarte a analizar las estadísticas y darte recomendaciones.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            onPressed: () {},
                            child: const Text(
                              'Consultar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // --- BARRA DE NAVEGACIÓN FLOTANTE UNIFICADA ---
    bottomNavigationBar: const CustomBottomBar(currentIndex: 3),
    );
  }

  // --- RENDERS AUXILIARES ---

  Widget _buildTopMetricCard(
    String label,
    String value,
    String rate,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF002244),
            ),
          ),
          Text(
            rate,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartItem(
    String label,
    double valueHeight,
    bool isActive, {
    String? labelBadge,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (isActive && labelBadge != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              labelBadge,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        const SizedBox(height: 4),
        Container(
          width: 14,
          height: valueHeight,
          decoration: BoxDecoration(
            color: isActive ? Colors.blue : Colors.blue.withValues(alpha: 0.25),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatusRow(Color color, String label, String value) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 9, color: Colors.black),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildHorizontalProgressBar(String label, double percentage, String total, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Con Expanded evitamos que el texto largo empuje los números fuera de la pantalla
            Expanded( 
              child: Text(
                label, 
                style: const TextStyle(fontSize: 10, color: Colors.black87),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Text(total, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black54)),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            minHeight: 5,
            backgroundColor: Colors.grey.shade100,
            color: color,
          ),
        )
      ],
    );
  }

  Widget _buildFallaRow(
    IconData icon,
    String title,
    String total,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 10, color: Colors.black),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          total,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildRatingBar(String label, double percentage, String count) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.black54)),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 5,
              backgroundColor: Colors.grey.shade100,
              color: Colors.orange,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(count, style: const TextStyle(fontSize: 9, color: Colors.black45)),
      ],
    );
  }
}
