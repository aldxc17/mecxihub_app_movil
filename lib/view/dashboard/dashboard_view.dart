import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/asistente_ia/asistente_ia_view.dart';
import 'package:mecxihub_app_movil/view/estadisticas/estadisticas_view.dart';
import 'package:mecxihub_app_movil/view/ordenes/ordenes_view.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';

class DashboardView extends StatefulWidget {
  final String tallerId;
  const DashboardView({super.key, this.tallerId = 'taller_01'});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  bool _showAllReviews = false;

  Future<String> _getTallerIdEfectivo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('taller_id');
    return (savedId != null && savedId.isNotEmpty) ? savedId : widget.tallerId;
  }

  Future<String> _getNombreUsuario() async {
    try {
      final userAuth = FirebaseAuth.instance.currentUser;
      if (userAuth?.email != null) {
        final query = await FirebaseFirestore.instance
            .collection('usuarios')
            .where('email', isEqualTo: userAuth!.email)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          return query.docs.first.data()['nombre_completo'] ?? 'Técnico';
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final String? userDocId = prefs.getString('user_doc_id');
      if (userDocId != null && userDocId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(userDocId)
            .get();
        if (doc.exists && doc.data() != null) {
          return doc.data()!['nombre_completo'] ?? 'Técnico';
        }
      }

      if (userAuth?.displayName != null && userAuth!.displayName!.isNotEmpty) {
        return userAuth.displayName!;
      }
    } catch (_) {}
    return 'Técnico';
  }

  Future<String> _getNombreTaller(String tallerId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString('nombre_taller');
      if (savedName != null && savedName.isNotEmpty) {
        return savedName;
      }

      final doc = await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerId)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        return data['nombre'] ?? data['nombre_taller'] ?? 'Tu Taller';
      }
    } catch (_) {}
    return 'Tu Taller';
  }

  String _formatearFechaResena(dynamic fechaRaw) {
    if (fechaRaw is Timestamp) {
      final DateTime dt = fechaRaw.toDate();
      final DateTime ahora = DateTime.now();
      final Duration diferencia = ahora.difference(dt);

      if (dt.day == ahora.day &&
          dt.month == ahora.month &&
          dt.year == ahora.year) {
        return 'Hoy';
      } else if (diferencia.inDays == 1) {
        return 'Ayer';
      } else if (diferencia.inDays < 7) {
        return 'Hace ${diferencia.inDays} días';
      } else if (diferencia.inDays < 30) {
        final int semanas = (diferencia.inDays / 7).floor();
        return 'Hace $semanas ${semanas == 1 ? 'semana' : 'semanas'}';
      } else {
        return '${dt.day}/${dt.month}/${dt.year}';
      }
    }
    return fechaRaw?.toString() ?? 'Hace un momento';
  }

  void _mostrarModalResponderResena({
    required BuildContext context,
    required String resenaDocId,
    required String clienteNombre,
    required String currentTallerId,
    String? respuestaExistente,
    Timestamp? fechaRespuestaTimestamp,
  }) {
    if (respuestaExistente != null && fechaRespuestaTimestamp != null) {
      final DateTime fechaRespuesta = fechaRespuestaTimestamp.toDate();
      final Duration diferencia = DateTime.now().difference(fechaRespuesta);

      if (diferencia.inHours >= 24) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ya pasaron más de 24 horas; la respuesta ya no se puede editar.',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }
    }

    final TextEditingController respuestaController = TextEditingController(
      text: respuestaExistente ?? '',
    );
    bool isSaving = false;
    String?
    errorMessage; // Variable para controlar el mensaje de error visual dentro del modal

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  Row(
                    children: [
                      const Icon(
                        Icons.mode_comment_outlined,
                        color: Color(0xFF0066FF),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          respuestaExistente != null
                              ? 'Editar respuesta a $clienteNombre'
                              : 'Comentar reseña de $clienteNombre',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF002244),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Mensaje de error visual dentro del modal (si existe)
                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orange,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextField(
                    controller: respuestaController,
                    maxLines: 4,
                    maxLength: 300,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Escribe tu respuesta pública como taller...',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 15,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: errorMessage != null
                              ? Colors.orange
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: errorMessage != null
                              ? Colors.orange
                              : const Color(0xFF0066FF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066FF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              final String textoRespuesta = respuestaController
                                  .text
                                  .trim();

                              if (textoRespuesta.isEmpty) {
                                // Actualizamos el estado del modal para mostrar el error visualmente arriba del TextField
                                setModalState(() {
                                  errorMessage =
                                      'Por favor escribe un mensaje antes de publicar.';
                                });
                                return;
                              }

                              // Limpiamos error si todo va bien
                              setModalState(() {
                                errorMessage = null;
                                isSaving = true;
                              });

                              try {
                                await FirebaseFirestore.instance
                                    .collection('resenas')
                                    .doc(resenaDocId)
                                    .update({
                                      'respuesta_taller': {
                                        'comentario': textoRespuesta,
                                        'fecha_respuesta':
                                            FieldValue.serverTimestamp(),
                                      },
                                    });

                                await NotificationService.registrarNotificacion(
                                  tallerId: currentTallerId,
                                  titulo: respuestaExistente != null
                                      ? 'Respuesta a reseña actualizada'
                                      : 'Respuesta publicada',
                                  descripcion:
                                      'Se ${respuestaExistente != null ? 'actualizó la' : 'publicó una'} respuesta a la reseña de $clienteNombre.',
                                  tipo: 'resena_respondida',
                                  tag: 'Reseñas',
                                );

                                if (context.mounted) {
                                  Navigator.pop(sheetContext);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '¡Comentario publicado con éxito!',
                                        style: TextStyle(fontSize: 15),
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                setModalState(() => isSaving = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Error al guardar comentario: $e',
                                        style: const TextStyle(fontSize: 15),
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              respuestaExistente != null
                                  ? 'Actualizar respuesta'
                                  : 'Publicar comentario',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _navegarAOrdenesConFiltro(BuildContext context, String? estadoFiltro) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => OrdenesView(filtroEstado: estadoFiltro),
      ),
      (route) => false,
    );
  }

  void _navegarAEstadisticas(BuildContext context) {
    final int diaActualIndex = DateTime.now().day - 1;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => EstadisticasView(
          tallerId: widget.tallerId,
          vistaModoInicial: 'Por Días',
          barraSeleccionadaInicial: diaActualIndex,
        ),
      ),
      (route) => false,
    );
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
            const CustomHeader(),
            Expanded(
              child: FutureBuilder<String>(
                future: _getTallerIdEfectivo(),
                builder: (context, idSnapshot) {
                  final String currentTallerId =
                      idSnapshot.data ?? widget.tallerId;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '¡Bienvenido, ',
                              style: TextStyle(
                                fontFamily: 'Verdana',
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF002244),
                              ),
                            ),
                            Expanded(
                              child: FutureBuilder<String>(
                                future: _getNombreUsuario(),
                                builder: (context, userSnapshot) {
                                  final nombreMostrado = userSnapshot.hasData
                                      ? userSnapshot.data!
                                      : 'Técnico';
                                  return Text(
                                    '$nombreMostrado!',
                                    style: const TextStyle(
                                      fontFamily: 'Verdana',
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0066FF),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('ordenes_trabajo')
                              .where('taller_id', isEqualTo: currentTallerId)
                              .snapshots(),
                          builder: (context, ordenesSnapshot) {
                            int enReparacionCount = 0;
                            int pendientesCount = 0;
                            int listasCount = 0;
                            double ingresosHoy = 0.0;

                            if (ordenesSnapshot.hasData) {
                              final docs = ordenesSnapshot.data!.docs;
                              final DateTime hoy = DateTime.now();

                              for (var doc in docs) {
                                final data = doc.data() as Map<String, dynamic>;
                                final String estado =
                                    data['estado']?.toString() ?? 'Pendiente';

                                if (estado == 'Cancelado' ||
                                    estado == 'Cancelada') {
                                  continue;
                                }

                                if (estado == 'En reparación') {
                                  enReparacionCount++;
                                } else if (estado == 'Pendiente') {
                                  pendientesCount++;
                                } else if (estado == 'Listo' ||
                                    estado == 'Listas') {
                                  listasCount++;
                                }

                                final dynamic fechaOrdenRaw =
                                    data['fecha_orden'];
                                bool esDeHoy = false;

                                if (fechaOrdenRaw is Timestamp) {
                                  final DateTime dt = fechaOrdenRaw.toDate();
                                  if (dt.day == hoy.day &&
                                      dt.month == hoy.month &&
                                      dt.year == hoy.year) {
                                    esDeHoy = true;
                                  }
                                }

                                if (esDeHoy) {
                                  final presupuesto =
                                      data['presupuesto']
                                          as Map<String, dynamic>? ??
                                      {};
                                  final double costo =
                                      (presupuesto['costo_estimado'] as num?)
                                          ?.toDouble() ??
                                      0.0;
                                  ingresosHoy += costo;
                                }
                              }
                            }

                            final int totalOrdenes =
                                enReparacionCount +
                                pendientesCount +
                                listasCount;
                            final String pctReparacion = totalOrdenes > 0
                                ? '${((enReparacionCount / totalOrdenes) * 100).round()}%'
                                : '0%';
                            final String pctPendientes = totalOrdenes > 0
                                ? '${((pendientesCount / totalOrdenes) * 100).round()}%'
                                : '0%';
                            final String pctListas = totalOrdenes > 0
                                ? '${((listasCount / totalOrdenes) * 100).round()}%'
                                : '0%';

                            return Column(
                              children: [
                                GridView.count(
                                  crossAxisCount: 2,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.25,
                                  children: [
                                    _buildMetricCard(
                                      icon: Icons.assignment_outlined,
                                      iconColor: Colors.blue,
                                      title: 'Órdenes activas',
                                      value: '$enReparacionCount',
                                      subtitle: 'En reparación',
                                      bgIcon:
                                          Icons.directions_car_filled_outlined,
                                      onTap: () => _navegarAOrdenesConFiltro(
                                        context,
                                        'En reparación',
                                      ),
                                    ),
                                    _buildMetricCard(
                                      icon: Icons.access_time,
                                      iconColor: Colors.orange,
                                      title: 'Pendientes',
                                      value: '$pendientesCount',
                                      subtitle: 'Por iniciar',
                                      bgIcon: Icons.build_outlined,
                                      onTap: () => _navegarAOrdenesConFiltro(
                                        context,
                                        'Pendiente',
                                      ),
                                    ),
                                    _buildMetricCard(
                                      icon: Icons.directions_car,
                                      iconColor: Colors.green,
                                      title: 'Vehículos Entregados',
                                      value: '$listasCount',
                                      subtitle: 'Entregados',
                                      bgIcon: Icons.directions_car_outlined,
                                      onTap: () => _navegarAOrdenesConFiltro(
                                        context,
                                        'Listo',
                                      ),
                                    ),
                                    _buildMetricCard(
                                      icon: Icons.monetization_on_outlined,
                                      iconColor: Colors.amber,
                                      title: 'Corte del día',
                                      value:
                                          '\$${ingresosHoy.toStringAsFixed(0)}',
                                      subtitle: 'MXN acumulados hoy',
                                      subtitleColor: Colors.green,
                                      bgIcon: Icons.bar_chart,
                                      onTap: () =>
                                          _navegarAEstadisticas(context),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                _buildIaBanner(context, accentBlue),
                                const SizedBox(height: 16),

                                _buildSectionHeader(
                                  'Órdenes por estado',
                                  showButton: false,
                                ),
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          const SizedBox(
                                            width: 105,
                                            height: 105,
                                          ),
                                          Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$totalOrdenes',
                                                style: const TextStyle(
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              const Text(
                                                'Total',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            _buildStatusRow(
                                              Colors.blue,
                                              'En reparación',
                                              '$enReparacionCount',
                                              pctReparacion,
                                              onTap: () =>
                                                  _navegarAOrdenesConFiltro(
                                                    context,
                                                    'En reparación',
                                                  ),
                                            ),
                                            const SizedBox(height: 6),
                                            _buildStatusRow(
                                              Colors.orange,
                                              'Pendientes',
                                              '$pendientesCount',
                                              pctPendientes,
                                              onTap: () =>
                                                  _navegarAOrdenesConFiltro(
                                                    context,
                                                    'Pendiente',
                                                  ),
                                            ),
                                            const SizedBox(height: 6),
                                            _buildStatusRow(
                                              Colors.green,
                                              'Listas',
                                              '$listasCount',
                                              pctListas,
                                              onTap: () =>
                                                  _navegarAOrdenesConFiltro(
                                                    context,
                                                    'Listo',
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        _buildSectionHeader(
                          'Reseñas recientes',
                          showButton: true,
                          buttonText: _showAllReviews
                              ? 'Ver menos'
                              : 'Ver todas',
                          onTap: () {
                            setState(() {
                              _showAllReviews = !_showAllReviews;
                            });
                          },
                        ),

                        FutureBuilder<String>(
                          future: _getNombreTaller(currentTallerId),
                          builder: (context, nombreTallerSnapshot) {
                            final String nombreTaller =
                                nombreTallerSnapshot.data ?? 'Tu Taller';

                            return StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('resenas')
                                  .where(
                                    'taller_id',
                                    isEqualTo: currentTallerId,
                                  )
                                  .snapshots(),
                              builder: (context, resenasSnapshot) {
                                if (resenasSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.all(20.0),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }

                                if (!resenasSnapshot.hasData ||
                                    resenasSnapshot.data!.docs.isEmpty) {
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey.shade200,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Aún no hay reseñas registradas para este taller.',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                final allReviews = resenasSnapshot.data!.docs;

                                allReviews.sort((a, b) {
                                  final aData =
                                      a.data() as Map<String, dynamic>;
                                  final bData =
                                      b.data() as Map<String, dynamic>;
                                  final aFecha =
                                      aData['fecha_resena'] as Timestamp?;
                                  final bFecha =
                                      bData['fecha_resena'] as Timestamp?;
                                  if (aFecha == null || bFecha == null)
                                    return 0;
                                  return bFecha.compareTo(aFecha);
                                });

                                final DateTime hoy = DateTime.now();
                                final todayReviews = allReviews.where((doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  final fechaRaw = data['fecha_resena'];
                                  if (fechaRaw is Timestamp) {
                                    final DateTime dt = fechaRaw.toDate();
                                    return dt.day == hoy.day &&
                                        dt.month == hoy.month &&
                                        dt.year == hoy.year;
                                  }
                                  return false;
                                }).toList();

                                final displayedDocs = _showAllReviews
                                    ? allReviews
                                    : (todayReviews.isNotEmpty
                                          ? todayReviews
                                          : allReviews.take(3).toList());

                                return ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: displayedDocs.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final doc = displayedDocs[index];
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final clienteInfo =
                                        data['cliente_info']
                                            as Map<String, dynamic>? ??
                                        {};

                                    final String nombre =
                                        clienteInfo['nombre'] ??
                                        data['usuario_nombre'] ??
                                        'Cliente MecXiHub';
                                    final String comentario =
                                        data['comentario'] ?? 'Sin comentario.';
                                    final int estrellas =
                                        (data['calificacion'] as num?)
                                            ?.round() ??
                                        5;
                                    final String fechaTexto =
                                        _formatearFechaResena(
                                          data['fecha_resena'],
                                        );

                                    final respuestaMap =
                                        data['respuesta_taller']
                                            as Map<String, dynamic>?;

                                    return _buildReviewCard(
                                      context: context,
                                      resenaDocId: doc.id,
                                      currentTallerId: currentTallerId,
                                      nombre: nombre,
                                      nombreTaller: nombreTaller,
                                      fecha: fechaTexto,
                                      estrellas: estrellas,
                                      comentario: comentario,
                                      respuestaMap: respuestaMap,
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 0),
    );
  }

  Widget _buildIaBanner(BuildContext context, Color accentBlue) {
    return Container(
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
                    const Icon(Icons.psychology, color: Colors.white, size: 40),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Asistente IA ✨',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'MecxiBot',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Describe síntomas para explorar posibles causas y revisiones recomendadas.',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentBlue,
                    minimumSize: const Size(double.infinity, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AsistenteIAView(),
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
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard({
    required BuildContext context,
    required String resenaDocId,
    required String currentTallerId,
    required String nombre,
    required String nombreTaller,
    required String fecha,
    required int estrellas,
    required String comentario,
    Map<String, dynamic>? respuestaMap,
  }) {
    final bool tieneRespuesta =
        respuestaMap != null &&
        (respuestaMap['comentario']?.toString().isNotEmpty ?? false);
    final String textoRespuesta = tieneRespuesta
        ? respuestaMap['comentario'].toString()
        : '';
    final String fechaRespuesta = tieneRespuesta
        ? _formatearFechaResena(respuestaMap['fecha_respuesta'])
        : '';
    final Timestamp? fechaRespuestaTs = respuestaMap != null
        ? (respuestaMap['fecha_respuesta'] as Timestamp?)
        : null;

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
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          Icons.star,
                          color: i < estrellas
                              ? Colors.amber
                              : Colors.grey.shade300,
                          size: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                fecha,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Text(
            comentario,
            style: const TextStyle(color: Colors.black87, fontSize: 15),
          ),

          if (tieneRespuesta) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5FF),
                borderRadius: BorderRadius.circular(10),
                border: const Border(
                  left: BorderSide(color: Color(0xFF0066FF), width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Semantics(
                          label: 'Respuesta de $nombreTaller',
                          child: Text(
                            'Respuesta de $nombreTaller',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF002244),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        fechaRespuesta,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    textoRespuesta,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => _mostrarModalResponderResena(
                context: context,
                resenaDocId: resenaDocId,
                clienteNombre: nombre,
                currentTallerId: currentTallerId,
                respuestaExistente: tieneRespuesta ? textoRespuesta : null,
                fechaRespuestaTimestamp: fechaRespuestaTs,
              ),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tieneRespuesta
                          ? Icons.edit_note
                          : Icons.chat_bubble_outline,
                      size: 16,
                      color: const Color(0xFF0066FF),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tieneRespuesta ? 'Editar respuesta' : 'Comentar',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF0066FF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                          fontSize: 15,
                          color: Colors.black87,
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
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: subtitleColor ?? Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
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
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF002244),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showButton)
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8.0,
                  horizontal: 8.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      buttonText,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.blue,
                      size: 18,
                    ),
                  ],
                ),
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
    String percentage, {
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: '$label: $count vehículos, $percentage',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 6.0),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                count,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  percentage,
                  style: TextStyle(
                    fontSize: 15,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on Text {
  Widget let(Widget Function(Text) cb) => cb(this);
}
