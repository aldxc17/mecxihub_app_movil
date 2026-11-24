import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mecxihub_app_movil/view/ordenes/crear_orden.dart';
import 'package:mecxihub_app_movil/view/ordenes/ordenes_detalles_view.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrdenesView extends StatefulWidget {
  final String tallerId;
  final String?
  filtroEstado; // 👈 Parámetro para recibir el filtro del Dashboard

  const OrdenesView({
    super.key,
    this.tallerId = 'taller_01',
    this.filtroEstado,
  });

  @override
  State<OrdenesView> createState() => _OrdenesViewState();
}

class _OrdenesViewState extends State<OrdenesView> {
  // Constantes de color corporativo
  final Color primaryDark = const Color(0xFF002244);
  final Color bgLight = const Color(0xFFF4F7FA);
  final Color accentBlue = const Color(0xFF0066FF);

  // Obtiene el taller_id activo de SharedPreferences o usa el valor por defecto
  Future<String> _getTallerIdEfectivo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('taller_id');
    return (savedId != null && savedId.isNotEmpty) ? savedId : widget.tallerId;
  }

  // --- 🛠️ HELPER SEGURO PARA CONVERTIR FECHA (TIMESTAMP O STRING DE LA WEB) ---
  DateTime _parseFechaOrden(dynamic rawFecha) {
    if (rawFecha == null) return DateTime.now();
    if (rawFecha is Timestamp) {
      return rawFecha.toDate();
    }
    if (rawFecha is String) {
      return DateTime.tryParse(rawFecha) ?? DateTime.now();
    }
    return DateTime.now();
  }

  // Función para obtener colores dinámicos según el tipo de falla/categoría
  Map<String, Color> _getColorsByCategoria(String categoria) {
    final cat = categoria.toLowerCase().trim();

    if (cat.contains('freno') || cat.contains('frenos')) {
      return {'bg': Colors.red.shade100, 'text': Colors.red.shade900};
    } else if (cat.contains('motor') || cat.contains('aceite')) {
      return {'bg': Colors.orange.shade100, 'text': Colors.orange.shade900};
    } else if (cat.contains('transmision') || cat.contains('caja')) {
      return {'bg': Colors.purple.shade100, 'text': Colors.purple.shade900};
    } else if (cat.contains('electrico') ||
        cat.contains('bateria') ||
        cat.contains('sistema eléctrico')) {
      return {'bg': Colors.amber.shade100, 'text': Colors.amber.shade900};
    } else if (cat.contains('suspension') || cat.contains('amortiguadores')) {
      return {'bg': Colors.teal.shade100, 'text': Colors.teal.shade900};
    } else if (cat.contains('clima') || cat.contains('aire')) {
      return {'bg': Colors.cyan.shade100, 'text': Colors.cyan.shade900};
    } else {
      return {'bg': Colors.blue.shade100, 'text': Colors.blue.shade900};
    }
  }

  // Controladores y estados de filtrado
  final TextEditingController _searchController = TextEditingController();
  late String _selectedStatusFilter;
  String _selectedSort = 'Más recientes';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Mapeo automático del filtro recibido hacia las pestañas de la vista
    if (widget.filtroEstado != null && widget.filtroEstado!.isNotEmpty) {
      if (widget.filtroEstado == 'En reparación') {
        _selectedStatusFilter = 'En rep.';
      } else if (widget.filtroEstado == 'Pendiente') {
        _selectedStatusFilter = 'Pendientes';
      } else if (widget.filtroEstado == 'Listo' ||
          widget.filtroEstado == 'Listas') {
        _selectedStatusFilter = 'Listas';
      } else {
        _selectedStatusFilter = widget.filtroEstado!;
      }
    } else {
      _selectedStatusFilter = 'Todas';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const CustomHeader(),
            Expanded(
              child: FutureBuilder<String>(
                future: _getTallerIdEfectivo(),
                builder: (context, idSnapshot) {
                  if (idSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final String targetTallerId =
                      idSnapshot.data ?? widget.tallerId;

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('ordenes_trabajo')
                        .where('taller_id', isEqualTo: targetTallerId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      // 1. Estado de carga inicial
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      // 2. Control de errores
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Error al cargar las órdenes desde Firebase.',
                            style: TextStyle(fontSize: 15, color: Colors.red),
                          ),
                        );
                      }

                      // 3. Mapeo de documentos Firestore -> Estructura de la vista
                      final docs = snapshot.data?.docs ?? [];

                      final List<Map<String, dynamic>> allOrders = docs.map((
                        doc,
                      ) {
                        final data = doc.data() as Map<String, dynamic>;

                        final vehiculo =
                            data['vehiculo'] as Map<String, dynamic>? ?? {};
                        final falla =
                            data['falla'] as Map<String, dynamic>? ?? {};
                        final presupuesto =
                            data['presupuesto'] as Map<String, dynamic>? ?? {};

                        final String status =
                            data['estado'] ?? data['status'] ?? 'Pendiente';

                        // 🛑 USO DE CONVERSIÓN SEGURA PARA FECHAS
                        final DateTime dateTimeParsed = _parseFechaOrden(
                          data['fecha_orden'],
                        );
                        String dateStr = 'Reciente';

                        final dt = dateTimeParsed;
                        final List<String> meses = [
                          'ene',
                          'feb',
                          'mar',
                          'abr',
                          'may',
                          'jun',
                          'jul',
                          'ago',
                          'sep',
                          'oct',
                          'nov',
                          'dic',
                        ];
                        final int hora = dt.hour > 12
                            ? dt.hour - 12
                            : (dt.hour == 0 ? 12 : dt.hour);
                        final String amPm = dt.hour >= 12 ? 'PM' : 'AM';
                        final String minutos = dt.minute.toString().padLeft(
                          2,
                          '0',
                        );

                        dateStr =
                            '${dt.day} ${meses[dt.month - 1]} ${dt.year} • $hora:$minutos $amPm';

                        // Colores e íconos dinámicos según el estado
                        Color statusColor = Colors.orange;
                        IconData icon = Icons.access_time;

                        if (status == 'En reparación') {
                          statusColor = Colors.blue;
                          icon = Icons.build_outlined;
                        } else if (status == 'Listo' || status == 'Listas') {
                          statusColor = Colors.green;
                          icon = Icons.check_circle_outline;
                        } else if (status == 'Cancelado' ||
                            status == 'Cancelada' ||
                            status == 'Canceladas') {
                          statusColor = Colors.red;
                          icon = Icons.cancel_outlined;
                        }

                        // 🛑 EXTRACCIÓN SEGURA DE DATOS DEL AUTO (CON .toString() PARA EVITAR ERROR DE TIPO CON INT)
                        final String marca =
                            vehiculo['marca']?.toString() ?? '';
                        final String modelo =
                            vehiculo['modelo']?.toString() ?? '';
                        final String anio = vehiculo['anio']?.toString() ?? '';
                        final String placas =
                            vehiculo['placas']?.toString() ?? '';
                        final String carStr = '$marca $modelo $anio • $placas'
                            .trim();

                        // Costos
                        final double priceRaw =
                            (presupuesto['costo_estimado'] as num?)
                                ?.toDouble() ??
                            0.0;
                        final String priceStr =
                            '\$${priceRaw.toStringAsFixed(0)} MXN';
                        final String categoriaFalla =
                            falla['categoria'] ?? 'General';
                        final String prioridadFalla =
                            falla['prioridad'] ?? 'media';

                        // Obtenemos los colores para la categoría de la falla
                        final categoriaColors = _getColorsByCategoria(
                          categoriaFalla,
                        );

                        // Definimos los colores para la prioridad
                        Color prioridadBg = Colors.orange.shade100;
                        Color prioridadText = Colors.orange.shade900;

                        if (prioridadFalla.toLowerCase() == 'alta') {
                          prioridadBg = Colors.red.shade100;
                          prioridadText = Colors.red.shade900;
                        } else if (prioridadFalla.toLowerCase() == 'baja') {
                          prioridadBg = Colors.green.shade100;
                          prioridadText = Colors.green.shade900;
                        }

                        return {
                          'id': doc.id,
                          'folio': data['folio'] ?? doc.id,
                          'client': data['cliente_nombre'] ?? 'Sin cliente',
                          'cliente_telefono': data['cliente_telefono'] ?? '',
                          'car': carStr.isEmpty
                              ? 'Vehículo sin especificar'
                              : carStr,
                          'transmision': vehiculo['transmision'] ?? 'Estándar',
                          'falla_descripcion':
                              falla['descripcion'] ?? 'Sin falla reportada',
                          'tags': [categoriaFalla, 'Prioridad $prioridadFalla'],
                          'tagColors': [categoriaColors['bg']!, prioridadBg],
                          'textTagColors': [
                            categoriaColors['text']!,
                            prioridadText,
                          ],
                          'status': status,
                          'statusColor': statusColor,
                          'dateStr': dateStr,
                          'dateTime': dateTimeParsed,
                          'priceRaw': priceRaw,
                          'priceStr': priceStr,
                          'icon': icon,
                        };
                      }).toList();

                      // 4. Cálculos dinámicos de los contadores en las pestañas
                      final int countTodas = allOrders.length;
                      final int countPendientes = allOrders
                          .where((o) => o['status'] == 'Pendiente')
                          .length;
                      final int countEnReparacion = allOrders
                          .where((o) => o['status'] == 'En reparación')
                          .length;
                      final int countListas = allOrders
                          .where(
                            (o) =>
                                o['status'] == 'Listo' ||
                                o['status'] == 'Listas',
                          )
                          .length;
                      final int countCanceladas = allOrders
                          .where(
                            (o) =>
                                o['status'] == 'Cancelado' ||
                                o['status'] == 'Cancelada' ||
                                o['status'] == 'Canceladas',
                          )
                          .length;

                      // 5. Filtrado combinado (Búsqueda + Pestaña activa)
                      List<Map<String, dynamic>> filteredOrders = allOrders
                          .where((order) {
                            bool matchesTab = true;
                            if (_selectedStatusFilter == 'Pendientes') {
                              matchesTab = order['status'] == 'Pendiente';
                            } else if (_selectedStatusFilter == 'En rep.') {
                              matchesTab = order['status'] == 'En reparación';
                            } else if (_selectedStatusFilter == 'Listas') {
                              matchesTab =
                                  order['status'] == 'Listo' ||
                                  order['status'] == 'Listas';
                            } else if (_selectedStatusFilter == 'Canceladas') {
                              matchesTab =
                                  order['status'] == 'Cancelado' ||
                                  order['status'] == 'Cancelada' ||
                                  order['status'] == 'Canceladas';
                            }

                            bool matchesSearch = true;
                            if (_searchQuery.isNotEmpty) {
                              final query = _searchQuery.toLowerCase();
                              final folio = order['folio']
                                  .toString()
                                  .toLowerCase();
                              final client = order['client']
                                  .toString()
                                  .toLowerCase();
                              final car = order['car'].toString().toLowerCase();
                              final tags = (order['tags'] as List<String>)
                                  .join(' ')
                                  .toLowerCase();

                              matchesSearch =
                                  folio.contains(query) ||
                                  client.contains(query) ||
                                  car.contains(query) ||
                                  tags.contains(query);
                            }

                            return matchesTab && matchesSearch;
                          })
                          .toList();

                      // 6. Ordenamiento dinámico
                      if (_selectedSort == 'Más recientes') {
                        filteredOrders.sort(
                          (a, b) => (b['dateTime'] as DateTime).compareTo(
                            a['dateTime'] as DateTime,
                          ),
                        );
                      } else if (_selectedSort == 'Más antiguas') {
                        filteredOrders.sort(
                          (a, b) => (a['dateTime'] as DateTime).compareTo(
                            b['dateTime'] as DateTime,
                          ),
                        );
                      } else if (_selectedSort == 'Mayor precio') {
                        filteredOrders.sort(
                          (a, b) => (b['priceRaw'] as double).compareTo(
                            a['priceRaw'] as double,
                          ),
                        );
                      } else if (_selectedSort == 'Menor precio') {
                        filteredOrders.sort(
                          (a, b) => (a['priceRaw'] as double).compareTo(
                            b['priceRaw'] as double,
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- TÍTULO DE LA VISTA Y BOTÓN NUEVA ORDEN ---
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        'Órdenes de trabajo',
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF002244),
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Administra y da seguimiento a todas las órdenes de tu taller.',
                                        style: TextStyle(
                                          fontSize: 15,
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
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const CrearOrden(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Nueva orden',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // --- BARRA DE BÚSQUEDA INTERACTIVA ---
                            Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search,
                                    color: Colors.grey,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      onChanged: (value) {
                                        setState(() {
                                          _searchQuery = value;
                                        });
                                      },
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Colors.black,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            'Buscar por cliente, vehículo, placa o folio...',
                                        hintStyle: TextStyle(
                                          color: Colors.grey.shade400,
                                          fontSize: 15,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  if (_searchQuery.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _searchController.clear();
                                          _searchQuery = '';
                                        });
                                      },
                                      child: const Icon(
                                        Icons.close,
                                        color: Colors.grey,
                                        size: 20,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // --- PESTAÑAS HORIZONTALES DE ESTADOS (FILTROS) ---
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _buildStatusTab(
                                    text: 'Todas',
                                    count: countTodas.toString(),
                                    mainColor: primaryDark,
                                    icon: Icons.list_alt,
                                    isActive: _selectedStatusFilter == 'Todas',
                                    onTap: () => setState(
                                      () => _selectedStatusFilter = 'Todas',
                                    ),
                                  ),
                                  _buildStatusTab(
                                    text: 'Pendientes',
                                    count: countPendientes.toString(),
                                    mainColor: Colors.orange,
                                    icon: Icons.access_time,
                                    isActive:
                                        _selectedStatusFilter == 'Pendientes',
                                    onTap: () => setState(
                                      () =>
                                          _selectedStatusFilter = 'Pendientes',
                                    ),
                                  ),
                                  _buildStatusTab(
                                    text: 'En rep.',
                                    count: countEnReparacion.toString(),
                                    mainColor: Colors.blue,
                                    icon: Icons.build_outlined,
                                    isActive:
                                        _selectedStatusFilter == 'En rep.',
                                    onTap: () => setState(
                                      () => _selectedStatusFilter = 'En rep.',
                                    ),
                                  ),
                                  _buildStatusTab(
                                    text: 'Listas',
                                    count: countListas.toString(),
                                    mainColor: Colors.green,
                                    icon: Icons.check_circle_outline,
                                    isActive: _selectedStatusFilter == 'Listas',
                                    onTap: () => setState(
                                      () => _selectedStatusFilter = 'Listas',
                                    ),
                                  ),
                                  _buildStatusTab(
                                    text: 'Canceladas',
                                    count: countCanceladas.toString(),
                                    mainColor: Colors.red,
                                    icon: Icons.cancel_outlined,
                                    isActive:
                                        _selectedStatusFilter == 'Canceladas',
                                    onTap: () => setState(
                                      () =>
                                          _selectedStatusFilter = 'Canceladas',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // --- ORDENAMIENTO Y CONTADOR DINÁMICO ---
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedSort,
                                      icon: const Icon(
                                        Icons.arrow_drop_down,
                                        size: 20,
                                        color: Colors.black,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Colors.black,
                                      ),
                                      onChanged: (String? newValue) {
                                        if (newValue != null) {
                                          setState(
                                            () => _selectedSort = newValue,
                                          );
                                        }
                                      },
                                      items:
                                          [
                                            'Más recientes',
                                            'Más antiguas',
                                            'Mayor precio',
                                            'Menor precio',
                                          ].map<DropdownMenuItem<String>>((
                                            String value,
                                          ) {
                                            return DropdownMenuItem<String>(
                                              value: value,
                                              child: Text(
                                                value,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                    ),
                                  ),
                                ),
                                Text(
                                  '${filteredOrders.length} órdenes',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // --- LISTA DE TARJETAS DESDE FIRESTORE O ESTADO VACÍO ---
                            if (filteredOrders.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(32),
                                alignment: Alignment.center,
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.inbox_outlined,
                                      size: 52,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No se encontraron órdenes',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.black87,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Intenta cambiar el término de búsqueda o la pestaña seleccionada.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filteredOrders.length,
                                itemBuilder: (context, index) {
                                  final item = filteredOrders[index];
                                  return _buildOrderCard(
                                    orderData: item,
                                    folio: item['folio'],
                                    client: item['client'],
                                    car: item['car'],
                                    tags: List<String>.from(item['tags']),
                                    tagColors: List<Color>.from(
                                      item['tagColors'],
                                    ),
                                    textTagColors: List<Color>.from(
                                      item['textTagColors'],
                                    ),
                                    status: item['status'],
                                    statusColor: item['statusColor'],
                                    date: item['dateStr'],
                                    price: item['priceStr'],
                                    icon: item['icon'],
                                    context: context,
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
      bottomNavigationBar: const CustomBottomBar(currentIndex: 1),
    );
  }

  // --- WIDGETS AUXILIARES REUTILIZABLES ---

  Widget _buildStatusTab({
    required String text,
    required String count,
    required Color mainColor,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? mainColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? mainColor : Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isActive ? Colors.white : mainColor),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isActive ? Colors.white : Colors.black87,
                  ),
                ),
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isActive ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard({
    required Map<String, dynamic> orderData,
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
    required BuildContext context,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrdenesDetallesView(
              docId: orderData['id'].toString(),
              orden: orderData,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: statusColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          folio,
                          style: const TextStyle(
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
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    client,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    car,
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(tags.length, (index) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: tagColors[index],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tags[index],
                                style: TextStyle(
                                  color: textTagColors[index],
                                  fontSize: 13,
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
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                date,
                                style: const TextStyle(
                                  fontSize: 13,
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
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                price,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
