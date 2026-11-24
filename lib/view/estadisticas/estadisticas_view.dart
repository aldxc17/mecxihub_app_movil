import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class EstadisticasView extends StatefulWidget {
  final String tallerId;
  final String? vistaModoInicial; // Parámetro opcional para forzar 'Por Días'
  final int?
  barraSeleccionadaInicial; // Parámetro opcional para seleccionar el día exacto (ej. hoy)

  const EstadisticasView({
    super.key,
    this.tallerId = 'taller_01',
    this.vistaModoInicial,
    this.barraSeleccionadaInicial,
  });

  @override
  State<EstadisticasView> createState() => _EstadisticasViewState();
}

class _EstadisticasViewState extends State<EstadisticasView> {
  // Modalidad de la gráfica: 'Por Meses' (Anual) o 'Por Días' (Mensual)
  late String _vistaModo;

  // Fecha de referencia seleccionada por el usuario
  DateTime _fechaSeleccionada = DateTime.now();

  // Índice de la barra seleccionada activamente mediante toque/click (-1 = ninguno)
  late int _indiceBarraSeleccionada;

  // --- NOMBRES DE LOS MESES EN ESPAÑOL ---
  final List<String> _mesesNombres = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  final List<String> _mesesAbreviados = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  @override
  void initState() {
    super.initState();
    // Configuramos los valores iniciales recibidos o los predeterminados
    _vistaModo = widget.vistaModoInicial ?? 'Por Meses';

    if (widget.barraSeleccionadaInicial != null) {
      _indiceBarraSeleccionada = widget.barraSeleccionadaInicial!;
    } else {
      _indiceBarraSeleccionada = -1;
    }
  }

  // --- OBTENER TALLER ID DE SHAREDPREFERENCES ---
  Future<String> _getTallerIdEfectivo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('taller_id');
    return (savedId != null && savedId.isNotEmpty) ? savedId : widget.tallerId;
  }

  // NAVEGAR MES / AÑO ANTERIOR
  void _retrocederPeriodo() {
    setState(() {
      _indiceBarraSeleccionada = -1;
      if (_vistaModo == 'Por Días') {
        _fechaSeleccionada = DateTime(
          _fechaSeleccionada.year,
          _fechaSeleccionada.month - 1,
          1,
        );
      } else {
        _fechaSeleccionada = DateTime(
          _fechaSeleccionada.year - 1,
          _fechaSeleccionada.month,
          1,
        );
      }
    });
  }

  // NAVEGAR MES / AÑO SIGUIENTE
  void _avanzarPeriodo() {
    setState(() {
      _indiceBarraSeleccionada = -1;
      if (_vistaModo == 'Por Días') {
        _fechaSeleccionada = DateTime(
          _fechaSeleccionada.year,
          _fechaSeleccionada.month + 1,
          1,
        );
      } else {
        _fechaSeleccionada = DateTime(
          _fechaSeleccionada.year + 1,
          _fechaSeleccionada.month,
          1,
        );
      }
    });
  }

  // FORMATO AUXILIAR DE NÚMEROS CON COMAS
  String _formatearMonto(double monto) {
    return '\$${monto.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} MXN';
  }

  @override
  Widget build(BuildContext context) {
    final Color bgLight = const Color(0xFFF4F7FA);
    final Color accentBlue = const Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: bgLight,
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // --- CABECERA OSCURA CON LOGO (MecXiHub) ---
            const CustomHeader(),

            // --- CONTENIDO CONECTADO A FIRESTORE ---
            Expanded(
              child: FutureBuilder<String>(
                future: _getTallerIdEfectivo(),
                builder: (context, idSnapshot) {
                  final String currentTallerId =
                      idSnapshot.data ?? widget.tallerId;

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('ordenes_trabajo')
                        .where('taller_id', isEqualTo: currentTallerId)
                        .snapshots(),
                    builder: (context, ordenesSnapshot) {
                      if (ordenesSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = ordenesSnapshot.data?.docs ?? [];
                      final DateTime ahora = DateTime.now();

                      // Variables de Métricas del Mes Actual
                      double ingresosMesAcc = 0.0;
                      int ordenesCompletadasMes = 0;
                      int vehiculosAtendidosMes = 0;
                      final Set<String> clientesUnicosMes = {};

                      // Conteo por estados generales
                      int completadasTotal = 0;
                      int enReparacionTotal = 0;
                      int pendientesTotal = 0;

                      // Desglose por categoría de falla / servicio
                      final Map<String, int> categoriaCounts = {};

                      // --- ESTRUCTURAS DINÁMICAS PARA LA GRÁFICA ---
                      late List<double> valoresGrafica;
                      late List<String> etiquetasGrafica;

                      if (_vistaModo == 'Por Días') {
                        final int diasEnMes = DateTime(
                          _fechaSeleccionada.year,
                          _fechaSeleccionada.month + 1,
                          0,
                        ).day;
                        valoresGrafica = List.filled(diasEnMes, 0.0);
                        etiquetasGrafica = List.generate(
                          diasEnMes,
                          (i) => '${i + 1}',
                        );
                      } else {
                        valoresGrafica = List.filled(12, 0.0);
                        etiquetasGrafica = List.from(_mesesAbreviados);
                      }

                      // Procesamiento de las Órdenes de Firestore
                      for (var doc in docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final String estado =
                            data['estado']?.toString() ?? 'Pendiente';

                        // 🔴 EXCLUIR ÓRDENES CANCELADAS
                        if (estado == 'Cancelado' || estado == 'Cancelada') {
                          continue;
                        }

                        final presupuesto =
                            data['presupuesto'] as Map<String, dynamic>? ?? {};
                        final double costo =
                            (presupuesto['costo_estimado'] as num?)
                                ?.toDouble() ??
                            0.0;
                        final fallaMap =
                            data['falla'] as Map<String, dynamic>? ?? {};
                        final String categoria =
                            fallaMap['categoria']?.toString() ?? 'General';

                        // Conteo Global de Estados Activos
                        if (estado == 'Listo' || estado == 'Listas') {
                          completadasTotal++;
                        } else if (estado == 'En reparación') {
                          enReparacionTotal++;
                        } else if (estado == 'Pendiente') {
                          pendientesTotal++;
                        }

                        // Conteo por Categoría
                        categoriaCounts[categoria] =
                            (categoriaCounts[categoria] ?? 0) + 1;

                        // Evaluación por Fecha de la Orden
                        final dynamic fechaOrdenRaw = data['fecha_orden'];
                        if (fechaOrdenRaw is Timestamp) {
                          final DateTime dt = fechaOrdenRaw.toDate();

                          // Métricas del Mes Actual
                          if (dt.year == ahora.year &&
                              dt.month == ahora.month) {
                            ingresosMesAcc += costo;
                            vehiculosAtendidosMes++;

                            if (estado == 'Listo' || estado == 'Listas') {
                              ordenesCompletadasMes++;
                            }

                            final String clienteKey =
                                data['cliente_telefono']?.toString() ??
                                data['cliente_email']?.toString() ??
                                data['cliente_nombre']?.toString() ??
                                doc.id;
                            if (clienteKey.isNotEmpty) {
                              clientesUnicosMes.add(clienteKey);
                            }
                          }

                          // Carga de la Gráfica
                          if (_vistaModo == 'Por Meses' &&
                              dt.year == _fechaSeleccionada.year) {
                            valoresGrafica[dt.month - 1] += costo;
                          } else if (_vistaModo == 'Por Días' &&
                              dt.year == _fechaSeleccionada.year &&
                              dt.month == _fechaSeleccionada.month) {
                            valoresGrafica[dt.day - 1] += costo;
                          }
                        }
                      }

                      final int totalOrdenesCalculadas =
                          completadasTotal +
                          enReparacionTotal +
                          pendientesTotal;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // TÍTULO DE LA PANTALLA
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        'Estadísticas del taller',
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF002244),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Resumen del rendimiento de tu taller.',
                                        style: TextStyle(
                                          fontSize: 15,
                                          color: Colors.black54,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // MINITARJETAS DE MÉTRICAS DEL MES
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.4,
                              children: [
                                _buildTopMetricCard(
                                  'Ingresos del mes',
                                  '\$${ingresosMesAcc.toStringAsFixed(0)}',
                                  'Mes actual',
                                  Colors.blue,
                                  Icons.monetization_on_outlined,
                                ),
                                _buildTopMetricCard(
                                  'Órdenes compl.',
                                  '$ordenesCompletadasMes',
                                  'Mes actual',
                                  Colors.green,
                                  Icons.assignment_turned_in_outlined,
                                ),
                                _buildTopMetricCard(
                                  'Vehículos atend.',
                                  '$vehiculosAtendidosMes',
                                  'Mes actual',
                                  Colors.orange,
                                  Icons.directions_car_filled_outlined,
                                ),
                                _buildTopMetricCard(
                                  'Clientes atend.',
                                  '${clientesUnicosMes.length}',
                                  'Mes actual',
                                  Colors.purple,
                                  Icons.people_outline,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // --- TARJETA DE GANANCIAS ---
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                                border: Border.all(color: Colors.grey.shade100),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: accentBlue.withValues(
                                                alpha: 0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(
                                              Icons.trending_up_rounded,
                                              color: accentBlue,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'Ganancias',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 17,
                                              color: Color(0xFF002244),
                                            ),
                                          ),
                                        ],
                                      ),

                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF4F7FA),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _vistaModo,
                                            icon: const Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              size: 20,
                                              color: Color(0xFF002244),
                                            ),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF002244),
                                            ),
                                            onChanged: (String? nuevoValor) {
                                              if (nuevoValor != null) {
                                                setState(() {
                                                  _vistaModo = nuevoValor;
                                                  _indiceBarraSeleccionada = -1;
                                                });
                                              }
                                            },
                                            items:
                                                <String>[
                                                  'Por Meses',
                                                  'Por Días',
                                                ].map<DropdownMenuItem<String>>(
                                                  (String value) {
                                                    return DropdownMenuItem<
                                                      String
                                                    >(
                                                      value: value,
                                                      child: Text(value),
                                                    );
                                                  },
                                                ).toList(),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F5FF),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.chevron_left_rounded,
                                            color: Color(0xFF0066FF),
                                          ),
                                          onPressed: _retrocederPeriodo,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        Expanded(
                                          child: Text(
                                            _vistaModo == 'Por Días'
                                                ? '${_mesesNombres[_fechaSeleccionada.month - 1]} ${_fechaSeleccionada.year}'
                                                : 'Año ${_fechaSeleccionada.year}',
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF002244),
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.chevron_right_rounded,
                                            color: Color(0xFF0066FF),
                                          ),
                                          onPressed: _avanzarPeriodo,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  Builder(
                                    builder: (context) {
                                      final double totalPeriodo = valoresGrafica
                                          .fold(0.0, (sum, item) => sum + item);
                                      final bool haySeleccion =
                                          _indiceBarraSeleccionada >= 0 &&
                                          _indiceBarraSeleccionada <
                                              valoresGrafica.length;

                                      final double montoMostrar = haySeleccion
                                          ? valoresGrafica[_indiceBarraSeleccionada]
                                          : totalPeriodo;

                                      final String etiquetaDetalle =
                                          haySeleccion
                                          ? (_vistaModo == 'Por Días'
                                                ? 'Día ${_indiceBarraSeleccionada + 1} de ${_mesesNombres[_fechaSeleccionada.month - 1]}:'
                                                : '${_mesesNombres[_indiceBarraSeleccionada]} ${_fechaSeleccionada.year}:')
                                          : 'Total del periodo:';

                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            etiquetaDetalle,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _formatearMonto(montoMostrar),
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF002244),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      );
                                    },
                                  ),

                                  const SizedBox(height: 16),

                                  SizedBox(
                                    height: 180,
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final double maxIngreso = valoresGrafica
                                            .reduce((a, b) => a > b ? a : b);
                                        final double maxBarHeight =
                                            constraints.maxHeight - 45;

                                        Widget chartContent = Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: List.generate(
                                            valoresGrafica.length,
                                            (index) {
                                              final double valor =
                                                  valoresGrafica[index];
                                              final double alturaBarra =
                                                  maxIngreso > 0
                                                  ? (valor / maxIngreso) *
                                                        maxBarHeight
                                                  : 6.0;
                                              final bool esElMaximo =
                                                  valor > 0 &&
                                                  valor == maxIngreso;
                                              final bool esSeleccionado =
                                                  index ==
                                                  _indiceBarraSeleccionada;

                                              return GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    _indiceBarraSeleccionada =
                                                        (_indiceBarraSeleccionada ==
                                                            index)
                                                        ? -1
                                                        : index;
                                                  });
                                                },
                                                child: Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal:
                                                        valoresGrafica.length >
                                                            12
                                                        ? 3.0
                                                        : 0.0,
                                                  ),
                                                  child: _buildBarChartItemTouch(
                                                    label:
                                                        etiquetasGrafica[index],
                                                    valueHeight:
                                                        alturaBarra < 6.0
                                                        ? 6.0
                                                        : alturaBarra,
                                                    valor: valor,
                                                    esMaximo: esElMaximo,
                                                    esSeleccionado:
                                                        esSeleccionado,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        );

                                        if (valoresGrafica.length >= 12) {
                                          return SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            physics:
                                                const BouncingScrollPhysics(),
                                            child: SizedBox(
                                              width:
                                                  valoresGrafica.length * 30.0,
                                              child: chartContent,
                                            ),
                                          );
                                        }

                                        return chartContent;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // --- FILA: ÓRDENES POR ESTADO Y FALLAS MÁS FRECUENTES ---
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Card Izquierda: Órdenes por estado
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    height: 240,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey.shade100,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Órdenes por estado',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: Color(0xFF002244),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 10),
                                        Center(
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              const SizedBox(
                                                width: 70,
                                                height: 70,
                                              ),
                                              Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '$totalOrdenesCalculadas',
                                                    style: const TextStyle(
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const Text(
                                                    'Total',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Expanded(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceEvenly,
                                            children: [
                                              _buildMiniStatusRow(
                                                Colors.blue,
                                                'Completadas',
                                                '$completadasTotal (${totalOrdenesCalculadas > 0 ? ((completadasTotal / totalOrdenesCalculadas) * 100).round() : 0}%)',
                                              ),
                                              _buildMiniStatusRow(
                                                Colors.orange,
                                                'En reparación',
                                                '$enReparacionTotal (${totalOrdenesCalculadas > 0 ? ((enReparacionTotal / totalOrdenesCalculadas) * 100).round() : 0}%)',
                                              ),
                                              _buildMiniStatusRow(
                                                Colors.green,
                                                'Pendientes',
                                                '$pendientesTotal (${totalOrdenesCalculadas > 0 ? ((pendientesTotal / totalOrdenesCalculadas) * 100).round() : 0}%)',
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Card Derecha: Fallas más frecuentes
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    height: 240,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey.shade100,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Fallas frecuentes',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: Color(0xFF002244),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 10),
                                        Expanded(
                                          child: categoriaCounts.isEmpty
                                              ? const Center(
                                                  child: Text(
                                                    'Sin fallas registradas',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                )
                                              : SingleChildScrollView(
                                                  physics:
                                                      const BouncingScrollPhysics(),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: categoriaCounts
                                                        .entries
                                                        .take(5)
                                                        .map((entry) {
                                                          return Padding(
                                                            padding:
                                                                const EdgeInsets.only(
                                                                  bottom: 10.0,
                                                                ),
                                                            child: _buildFallaRow(
                                                              Icons
                                                                  .build_circle_outlined,
                                                              entry.key,
                                                              '${entry.value} (${docs.isNotEmpty ? ((entry.value / docs.length) * 100).round() : 0}%)',
                                                              Colors.purple,
                                                            ),
                                                          );
                                                        })
                                                        .toList(),
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // --- CARD INFERIOR ANCHO COMPLETO: CALIFICACIÓN PROMEDIO ---
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('resenas')
                                  .where(
                                    'taller_id',
                                    isEqualTo: currentTallerId,
                                  )
                                  .snapshots(),
                              builder: (context, resenasSnapshot) {
                                final resenasDocs =
                                    resenasSnapshot.data?.docs ?? [];
                                double sumaCalificaciones = 0.0;
                                final List<int> conteoEstrellas = List.filled(
                                  5,
                                  0,
                                );

                                for (var rDoc in resenasDocs) {
                                  final rData =
                                      rDoc.data() as Map<String, dynamic>;
                                  final double calif =
                                      (rData['calificacion'] as num?)
                                          ?.toDouble() ??
                                      5.0;
                                  sumaCalificaciones += calif;

                                  final int starIdx = calif.round().clamp(1, 5);
                                  conteoEstrellas[5 - starIdx]++;
                                }

                                final int totalResenas = resenasDocs.length;
                                final double promedio = totalResenas > 0
                                    ? (sumaCalificaciones / totalResenas)
                                    : 0.0;

                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.grey.shade100,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Calificación promedio',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Color(0xFF002244),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withValues(
                                                alpha: 0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              promedio >= 4.5
                                                  ? 'Excelente'
                                                  : (promedio >= 3.5
                                                        ? 'Bueno'
                                                        : (promedio > 0
                                                              ? 'Regular'
                                                              : 'Sin reseñas')),
                                              style: const TextStyle(
                                                color: Colors.green,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            promedio > 0
                                                ? promedio.toStringAsFixed(1)
                                                : 'N/A',
                                            style: const TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF002244),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: List.generate(
                                                    5,
                                                    (i) => Icon(
                                                      Icons.star,
                                                      color:
                                                          i < promedio.round()
                                                          ? Colors.amber
                                                          : Colors
                                                                .grey
                                                                .shade300,
                                                      size: 18,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'En base a $totalResenas reseña${totalResenas == 1 ? '' : 's'} recibidas',
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.grey,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),

                                      Column(
                                        children: List.generate(5, (index) {
                                          final int estrellasNum = 5 - index;
                                          final int cantidad =
                                              conteoEstrellas[index];
                                          final double pct = totalResenas > 0
                                              ? (cantidad / totalResenas)
                                              : 0.0;

                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 4.0,
                                            ),
                                            child: _buildRatingBar(
                                              '$estrellasNum ★',
                                              pct,
                                              '$cantidad (${(pct * 100).round()}%)',
                                            ),
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF002244),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            rate,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartItemTouch({
    required String label,
    required double valueHeight,
    required double valor,
    required bool esMaximo,
    required bool esSeleccionado,
  }) {
    String valorTexto = '';
    if (valor >= 1000) {
      valorTexto = '\$${(valor / 1000).toStringAsFixed(1)}k';
    } else if (valor > 0) {
      valorTexto = '\$${valor.toInt()}';
    }

    final Color colorBarra = esSeleccionado
        ? const Color(0xFF002244)
        : (esMaximo ? Colors.green : const Color(0xFF0066FF));

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (valor > 0)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: esSeleccionado
                  ? const Color(0xFF002244)
                  : (esMaximo
                        ? Colors.green.shade700
                        : const Color(0xFF0066FF).withValues(alpha: 0.85)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              valorTexto,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        else
          const SizedBox(height: 20),

        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: esSeleccionado ? 20 : 16,
          height: valueHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colorBarra, colorBarra.withValues(alpha: 0.65)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(10),
            border: esSeleccionado
                ? Border.all(color: Colors.amber, width: 1.5)
                : null,
            boxShadow: (esMaximo || esSeleccionado)
                ? [
                    BoxShadow(
                      color: colorBarra.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
        ),

        const SizedBox(height: 6),

        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: esSeleccionado
                ? const Color(0xFF0066FF)
                : (esMaximo ? Colors.green.shade800 : Colors.black54),
            fontWeight: (esMaximo || esSeleccionado)
                ? FontWeight.bold
                : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatusRow(Color color, String label, String value) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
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
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          total,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildRatingBar(String label, double percentage, String count) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 10,
              backgroundColor: Colors.grey.shade100,
              color: Colors.amber,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 70,
          child: Text(
            count,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
