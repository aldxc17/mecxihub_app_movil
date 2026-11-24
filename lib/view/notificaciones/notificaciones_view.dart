import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class NotificacionesView extends StatefulWidget {
  final String tallerId;

  const NotificacionesView({super.key, this.tallerId = 'taller_01'});

  @override
  State<NotificacionesView> createState() => _NotificacionesViewState();
}

class _NotificacionesViewState extends State<NotificacionesView> {
  String _filtroSeleccionado = 'Todas';

  // --- OBTENER TALLER ID DE SHAREDPREFERENCES (SEGURO CONTRA NULL) ---
  Future<String> _getTallerIdEfectivo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString('taller_id');
      if (savedId != null && savedId.isNotEmpty) {
        return savedId;
      }
    } catch (_) {}

    return widget.tallerId.isNotEmpty ? widget.tallerId : 'taller_01';
  }

  // --- FORMATEADOR DE HORA ---
  String _formatearHora(Timestamp? timestamp) {
    if (timestamp == null) return 'Ahora';
    final dt = timestamp.toDate();
    final hora = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hora:$min $amPm';
  }

  // --- CONFIGURACIÓN DE ICONOS Y COLORES POR TIPO ---
  Map<String, dynamic> _getConfigTipo(String tipo) {
    switch (tipo) {
      case 'orden_nueva':
        return {
          'icon': Icons.assignment_add,
          'color': const Color(0xFF0066FF),
          'tagColor': const Color(0xFF0066FF),
        };
      case 'estado_actualizado':
        return {
          'icon': Icons.sync,
          'color': Colors.orange,
          'tagColor': Colors.orange,
        };
      case 'trabajador_nuevo':
        return {
          'icon': Icons.person_add_alt_1_outlined,
          'color': Colors.green,
          'tagColor': Colors.green,
        };
      case 'foto_actualizada':
        return {
          'icon': Icons.camera_alt_outlined,
          'color': Colors.purple,
          'tagColor': Colors.purple,
        };
      default:
        return {
          'icon': Icons.notifications_none,
          'color': Colors.blueGrey,
          'tagColor': Colors.blueGrey,
        };
    }
  }

  // --- FUNCIÓN AUXILIAR SEGURA PARA EXTRAER TIMESTAMP ---
  Timestamp? _obtenerTimestamp(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawFecha = data['fecha'];
    if (rawFecha is Timestamp) {
      return rawFecha;
    } else if (rawFecha is String) {
      final parsedDate = DateTime.tryParse(rawFecha);
      if (parsedDate != null) {
        return Timestamp.fromDate(parsedDate);
      }
    }
    return null;
  }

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
            // CABECERA CON LOGO
            const CustomHeader(),
            const SizedBox(height: 8),

            // CUERPO DESLIZABLE
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: bgLight),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  child: Column(
                    children: [
                      // ENCABEZADO DE PANTALLA
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24.0,
                          vertical: 12.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Notificaciones',
                                    style: TextStyle(
                                      color: Color(0xFF002244),
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Mantente al día con lo que sucede en tu taller.',
                                    style: TextStyle(
                                      color: Colors.black54,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // FILTROS HORIZONTALES (ÁREA TÁCTIL AMPLIADA > 48DP)
                      _buildFilterCategories(accentBlue),

                      // CONSULTA Y LISTADO DESDE FIRESTORE EN TIEMPO REAL
                      Expanded(
                        child: FutureBuilder<String>(
                          future: _getTallerIdEfectivo(),
                          builder: (context, idSnapshot) {
                            final currentTallerId =
                                idSnapshot.data ?? 'taller_01';

                            return StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('notificaciones')
                                  .where(
                                    'taller_id',
                                    isEqualTo: currentTallerId,
                                  )
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                if (!snapshot.hasData ||
                                    snapshot.data!.docs.isEmpty) {
                                  return const Center(
                                    child: Text(
                                      'No hay notificaciones registradas.',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 15,
                                      ),
                                    ),
                                  );
                                }

                                final docs = snapshot.data!.docs;

                                // Ordenamiento por fecha descendente de forma segura
                                docs.sort((a, b) {
                                  final aFecha = _obtenerTimestamp(a);
                                  final bFecha = _obtenerTimestamp(b);
                                  if (aFecha == null || bFecha == null)
                                    return 0;
                                  return bFecha.compareTo(aFecha);
                                });

                                // Filtrado local por la etiqueta (tag) seleccionada
                                final docsFiltrados = docs.where((doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  if (_filtroSeleccionado == 'Todas')
                                    return true;
                                  return (data['tag']?.toString() ?? '') ==
                                      _filtroSeleccionado;
                                }).toList();

                                if (docsFiltrados.isEmpty) {
                                  return const Center(
                                    child: Text(
                                      'No hay notificaciones en este filtro.',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 15,
                                      ),
                                    ),
                                  );
                                }

                                // Agrupación temporal: Hoy, Ayer, Anteriores
                                final DateTime hoy = DateTime.now();
                                final List<QueryDocumentSnapshot> notifHoy = [];
                                final List<QueryDocumentSnapshot> notifAyer =
                                    [];
                                final List<QueryDocumentSnapshot>
                                notifAnteriores = [];

                                for (var doc in docsFiltrados) {
                                  final dtTimestamp = _obtenerTimestamp(doc);

                                  if (dtTimestamp != null) {
                                    final dt = dtTimestamp.toDate();
                                    final diffDias = hoy.difference(dt).inDays;

                                    if (dt.day == hoy.day &&
                                        dt.month == hoy.month &&
                                        dt.year == hoy.year) {
                                      notifHoy.add(doc);
                                    } else if (diffDias == 1 ||
                                        (dt.day == hoy.day - 1 &&
                                            dt.month == hoy.month)) {
                                      notifAyer.add(doc);
                                    } else {
                                      notifAnteriores.add(doc);
                                    }
                                  } else {
                                    notifHoy.add(doc);
                                  }
                                }

                                return SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (notifHoy.isNotEmpty) ...[
                                        _buildSectionTitle('Hoy'),
                                        ...notifHoy.map(
                                          (doc) => _renderNotificationCard(doc),
                                        ),
                                      ],
                                      if (notifAyer.isNotEmpty) ...[
                                        _buildSectionTitle('Ayer'),
                                        ...notifAyer.map(
                                          (doc) => _renderNotificationCard(doc),
                                        ),
                                      ],
                                      if (notifAnteriores.isNotEmpty) ...[
                                        _buildSectionTitle('Anteriores'),
                                        ...notifAnteriores.map(
                                          (doc) => _renderNotificationCard(doc),
                                        ),
                                      ],
                                      const SizedBox(height: 20),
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
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 0),
    );
  }

  // TARJETA INDIVIDUAL DE NOTIFICACIÓN
  Widget _renderNotificationCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final config = _getConfigTipo(data['tipo']?.toString() ?? '');
    final timestampCard = _obtenerTimestamp(doc);

    return GestureDetector(
      onTap: () {
        if (data['leido'] == false) {
          FirebaseFirestore.instance
              .collection('notificaciones')
              .doc(doc.id)
              .update({'leido': true});
        }
      },
      child: _buildNotificationItem(
        icon: config['icon'],
        iconColor: config['color'],
        title: data['titulo'] ?? 'Notificación',
        description: data['descripcion'] ?? '',
        time: _formatearHora(timestampCard),
        tag: data['tag'] ?? 'General',
        tagColor: config['tagColor'],
        isUnread: !(data['leido'] ?? true),
      ),
    );
  }

  // BARRA DE FILTROS CORTOS (ALTURA MÍNIMA 48DP)
  Widget _buildFilterCategories(Color accentBlue) {
    final List<String> categorias = ['Todas', 'Órdenes', 'Perfil'];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: categorias.map((cat) {
            final isSelected = _filtroSeleccionado == cat;
            return GestureDetector(
              onTap: () => setState(() => _filtroSeleccionado = cat),
              child: _buildFilterChip(cat, isSelected, accentBlue),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String title, bool isSelected, Color accentBlue) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? accentBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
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
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnread ? const Color(0xFFF0F5FF) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isUnread
            ? Border.all(color: const Color(0xFF0066FF).withValues(alpha: 0.3))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: iconColor.withValues(alpha: 0.1),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF002244),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tagColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: tagColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUnread)
            Padding(
              padding: const EdgeInsets.only(left: 8.0, top: 4.0),
              child: CircleAvatar(
                radius: 5,
                backgroundColor: const Color(0xFF0066FF),
              ),
            ),
        ],
      ),
    );
  }
}
