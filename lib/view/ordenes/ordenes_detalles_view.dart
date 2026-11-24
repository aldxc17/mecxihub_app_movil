import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mecxihub_app_movil/view/ordenes/editar_orden.dart';
import 'package:mecxihub_app_movil/view/ordenes/reporte_orden_view.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';

class OrdenesDetallesView extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> orden;

  const OrdenesDetallesView({
    super.key,
    required this.docId,
    required this.orden,
  });

  @override
  State<OrdenesDetallesView> createState() => _OrdenesDetallesViewState();
}

class _OrdenesDetallesViewState extends State<OrdenesDetallesView> {
  // Estado local para la sección de fallas dinámicas
  final List<Map<String, dynamic>> _nuevasFallasList = [];
  bool _isSavingFalla = false;

  // --- OBTENER TALLER ID EFECTIVO ---
  Future<String> _getTallerIdEfectivo(Map<String, dynamic> currentData) async {
    final String? tallerIdDirecto = currentData['taller_id']?.toString();
    if (tallerIdDirecto != null && tallerIdDirecto.isNotEmpty) {
      return tallerIdDirecto;
    }
    return widget.orden['taller_id']?.toString() ?? 'taller_01';
  }

  // --- VERIFICAR SI LA ORDEN ESTÁ CANCELADA ---
  bool _esOrdenCancelada(Map<String, dynamic> currentData) {
    final String estatus =
        (currentData['estado'] ?? currentData['status'] ?? 'Pendiente')
            .toString()
            .toLowerCase();
    return estatus == 'cancelado' || estatus == 'cancelada';
  }

  // --- VERIFICAR SI LA ORDEN ESTÁ LISTA ---
  bool _esOrdenLista(Map<String, dynamic> currentData) {
    final String estatus =
        (currentData['estado'] ?? currentData['status'] ?? 'Pendiente')
            .toString()
            .toLowerCase();
    return estatus == 'listo' || estatus == 'listas';
  }

  // --- 🛠️ HELPER PARA PARSEAR PRECIOS TIPO STRING/RANGO ---
  double _parsePrecioString(dynamic precioRaw) {
    if (precioRaw == null) return 0.0;
    String precioStr = precioRaw.toString().trim();

    if (precioStr.contains('-')) {
      precioStr = precioStr.split('-').first.trim();
    }

    precioStr = precioStr.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(precioStr) ?? 0.0;
  }

  // --- MÉTODO PARA ACTUALIZAR ESTATUS EN FIRESTORE Y NOTIFICAR ---
  Future<void> _actualizarEstadoInFirestore(
    BuildContext context,
    String nuevoEstado,
    Map<String, dynamic> currentData,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update({'estado': nuevoEstado});

      final String tallerId = await _getTallerIdEfectivo(currentData);
      final String folio = currentData['folio']?.toString() ?? widget.docId;
      final Map<String, dynamic>? vehiculo =
          currentData['vehiculo'] as Map<String, dynamic>?;

      await NotificationService.notificarEstadoCambiado(
        tallerId: tallerId,
        folio: folio,
        marca: vehiculo?['marca']?.toString() ?? '',
        modelo: vehiculo?['modelo']?.toString() ?? '',
        nuevoEstado: nuevoEstado,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Estatus actualizado a "$nuevoEstado" con éxito',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al actualizar el estatus: $e',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- SUBIR FOTO DE VEHÍCULO A FIREBASE STORAGE ---
  Future<void> _subirFotoVehiculo(
    BuildContext context,
    ImageSource source,
    Map<String, dynamic> currentData,
  ) async {
    if (_esOrdenCancelada(currentData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se puede modificar la foto: la orden está cancelada.',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 800,
    );

    if (pickedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Subiendo foto del vehículo...',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final List<int> imageBytes = await pickedFile.readAsBytes();
      final String tallerId = await _getTallerIdEfectivo(currentData);

      final Reference ref = FirebaseStorage.instance.ref().child(
        'talleres/$tallerId/ordenes/${widget.docId}/vehiculo_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final UploadTask uploadTask = ref.putData(
        Uint8List.fromList(imageBytes),
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update({'vehiculo.foto_url': downloadUrl});

      final String folio = currentData['folio']?.toString() ?? widget.docId;
      final Map<String, dynamic>? vehiculo =
          currentData['vehiculo'] as Map<String, dynamic>?;
      final String vehiculoInfo =
          '${vehiculo?['marca'] ?? ''} ${vehiculo?['modelo'] ?? ''}'.trim();

      await NotificationService.registrarNotificacion(
        tallerId: tallerId,
        titulo: 'Foto de vehículo actualizada',
        descripcion:
            'Se actualizó la fotografía del vehículo para la orden #$folio ($vehiculoInfo).',
        tipo: 'foto_vehiculo_actualizada',
        tag: 'Órdenes',
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '¡Foto del vehículo actualizada con éxito!',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al subir la imagen: $e',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- SUBIR FOTO DE EVIDENCIA A FIREBASE STORAGE ---
  Future<void> _subirFotoEvidencia(
    BuildContext context,
    ImageSource source,
    Map<String, dynamic> currentData,
  ) async {
    if (_esOrdenCancelada(currentData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pueden agregar evidencias: la orden está cancelada.',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 800,
    );

    if (pickedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Subiendo evidencia...',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final List<int> imageBytes = await pickedFile.readAsBytes();
      final String tallerId = await _getTallerIdEfectivo(currentData);

      final Reference ref = FirebaseStorage.instance.ref().child(
        'talleres/$tallerId/ordenes/${widget.docId}/evidencias/evidencia_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final UploadTask uploadTask = ref.putData(
        Uint8List.fromList(imageBytes),
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update({
            'evidencias': FieldValue.arrayUnion([downloadUrl]),
          });

      final String folio = currentData['folio']?.toString() ?? widget.docId;

      await NotificationService.registrarNotificacion(
        tallerId: tallerId,
        titulo: 'Nueva evidencia fotográfica',
        descripcion:
            'Se añadió una nueva evidencia fotográfica a la orden #$folio.',
        tipo: 'evidencia_agregada',
        tag: 'Órdenes',
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '¡Evidencia guardada con éxito!',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al guardar evidencia: $e',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- MODAL PARA SELECCIONAR ORIGEN DE LA EVIDENCIA ---
  void _mostrarOpcionesEvidencia(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) {
    if (_esOrdenCancelada(currentData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Acción no permitida: la orden está cancelada.',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Agregar Evidencia de la Orden',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text(
                  'Tomar foto con la cámara',
                  style: TextStyle(fontSize: 15),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoEvidencia(context, ImageSource.camera, currentData);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: Color(0xFF0066FF),
                ),
                title: const Text(
                  'Elegir de la galería',
                  style: TextStyle(fontSize: 15),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoEvidencia(
                    context,
                    ImageSource.gallery,
                    currentData,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- MODAL PARA ELEGIR CÁMARA O GALERÍA (FOTO VEHÍCULO) ---
  void _mostrarOpcionesFoto(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) {
    if (_esOrdenCancelada(currentData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Acción no permitida: la orden está cancelada.',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Seleccionar Foto del Vehículo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text(
                  'Tomar foto con la cámara',
                  style: TextStyle(fontSize: 15),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoVehiculo(context, ImageSource.camera, currentData);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: Color(0xFF0066FF),
                ),
                title: const Text(
                  'Elegir de la galería',
                  style: TextStyle(fontSize: 15),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoVehiculo(context, ImageSource.gallery, currentData);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- DIALOGO PARA AGREGAR NUEVA FALLA HOMOLOGADO CON PRECIO Y TRABAJADOR ---
  Future<void> _mostrarDialogoAgregarFalla(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) async {
    if (_esOrdenCancelada(currentData) || _esOrdenLista(currentData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Acción no permitida: la orden está cancelada o lista.',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final TextEditingController descController = TextEditingController();
    final TextEditingController precioController = TextEditingController(
      text: '',
    );
    List<Map<String, dynamic>> serviciosTaller = [];
    List<String> equipoTaller = [];
    bool isLoadingServicios = true;
    String? categoriaSeleccionada;
    double precioServicioSeleccionado = 0.0;
    String? trabajadorSeleccionado;

    try {
      final String tallerIdEfectivo = await _getTallerIdEfectivo(currentData);
      final docSnapshot = await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerIdEfectivo)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        final rawData = docSnapshot.data() as Map<String, dynamic>;

        // 1. Cargar servicios activos del taller
        if (rawData['servicios_count'] != null &&
            rawData['servicios_count'] is List) {
          final List<dynamic> rawList = rawData['servicios_count'];
          serviciosTaller = rawList
              .map((e) => Map<String, dynamic>.from(e))
              .where((servicio) {
                final dynamic activoVal =
                    servicio['activo'] ?? servicio['status'];
                if (activoVal == false ||
                    activoVal == 'Inactivo' ||
                    activoVal == 'inactivo') {
                  return false;
                }
                return true;
              })
              .toList();
        }
      }

      // 2. Cargar personal desde la subcolección 'personal'
      final personalSnapshot = await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerIdEfectivo)
          .collection('personal')
          .get();

      final List<String> nombresPersonal = [];
      for (var doc in personalSnapshot.docs) {
        final pData = doc.data();
        final bool activo = pData['activo'] ?? true;
        if (activo) {
          final String nombre = pData['nombre']?.toString() ?? '';
          if (nombre.isNotEmpty) {
            nombresPersonal.add(nombre);
          }
        }
      }
      equipoTaller = nombresPersonal;
    } catch (e) {
      debugPrint('Error cargando servicios/equipo del taller: $e');
    } finally {
      isLoadingServicios = false;
    }

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Agregar Falla o Síntoma',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Descripción de la falla *',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Describe el síntoma (mín. 5 caracteres)...',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.all(10),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Categoría (Servicio activo) *',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    isLoadingServicios
                        ? const Center(child: CircularProgressIndicator())
                        : DropdownButtonFormField<String>(
                            value: categoriaSeleccionada,
                            hint: const Text(
                              'Selecciona un servicio activo',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey,
                              ),
                            ),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              isDense: true,
                            ),
                            isExpanded: true,
                            items: serviciosTaller.map((servicio) {
                              final nombreServicio =
                                  servicio['nombre']?.toString() ?? '';
                              final String precioServicioStr =
                                  servicio['precio']?.toString() ?? '0';
                              return DropdownMenuItem<String>(
                                value: nombreServicio,
                                child: Text(
                                  '$nombreServicio (\$$precioServicioStr)',
                                  style: const TextStyle(fontSize: 15),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setStateDialog(() {
                                  categoriaSeleccionada = val;
                                  final servicioSel = serviciosTaller
                                      .firstWhere(
                                        (s) => s['nombre'] == val,
                                        orElse: () => {},
                                      );
                                  if (servicioSel.isNotEmpty) {
                                    final double precioSrv = _parsePrecioString(
                                      servicioSel['precio'],
                                    );
                                    precioServicioSeleccionado = precioSrv;
                                    precioController.text = precioSrv > 0
                                        ? precioSrv.toStringAsFixed(2)
                                        : '';
                                  }
                                });
                              }
                            },
                          ),
                    const SizedBox(height: 12),
                    const Text(
                      'Precio de esta falla/servicio (MXN) *',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: precioController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 15,
                        ),
                        prefixIcon: const Icon(
                          Icons.attach_money,
                          size: 18,
                          color: Colors.grey,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        isDense: true,
                      ),
                      onChanged: (val) {
                        precioServicioSeleccionado =
                            double.tryParse(val.trim()) ?? 0.0;
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Asignar trabajador',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      value: (equipoTaller.contains(trabajadorSeleccionado))
                          ? trabajadorSeleccionado
                          : null,
                      hint: const Text(
                        'Selecciona un mecánico',
                        style: TextStyle(fontSize: 15, color: Colors.grey),
                      ),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        isDense: true,
                      ),
                      isExpanded: true,
                      items: equipoTaller.map((nombreTrabajador) {
                        return DropdownMenuItem<String>(
                          value: nombreTrabajador,
                          child: Text(
                            nombreTrabajador,
                            style: const TextStyle(fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setStateDialog(() {
                          trabajadorSeleccionado = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(fontSize: 15, color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    final String descripcionTexto = descController.text.trim();
                    final double precioFinal =
                        double.tryParse(precioController.text.trim()) ??
                        precioServicioSeleccionado;

                    if (descripcionTexto.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Por favor escribe la descripción de la falla',
                            style: TextStyle(fontSize: 15),
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (descripcionTexto.length < 5) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'La descripción debe tener al menos 5 caracteres',
                            style: TextStyle(fontSize: 15),
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (categoriaSeleccionada == null ||
                        categoriaSeleccionada!.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Por favor selecciona una categoría o servicio activo',
                            style: TextStyle(fontSize: 15),
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);
                    await _guardarNuevaFallaFirestore(
                      descripcionTexto,
                      categoriaSeleccionada!,
                      precioFinal,
                      trabajadorSeleccionado ?? 'Sin asignar',
                      currentData,
                    );
                  },
                  child: const Text(
                    'Guardar falla',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _guardarNuevaFallaFirestore(
    String desc,
    String cat,
    double precio,
    String trabajador,
    Map<String, dynamic> currentData,
  ) async {
    if (_esOrdenCancelada(currentData)) return;

    setState(() => _isSavingFalla = true);
    try {
      final nuevaFalla = {
        'descripcion': desc,
        'categoria': cat,
        'precio': precio,
        'prioridad': 'media',
        'trabajador_asignado': trabajador,
      };

      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update({
            'fallas_multiples': FieldValue.arrayUnion([nuevaFalla]),
          });

      final List<dynamic> fallasExistentes =
          currentData['fallas_multiples'] as List<dynamic>? ?? [];
      double costoTotalActual = 0.0;
      for (var f in fallasExistentes) {
        final mapF = f as Map<String, dynamic>? ?? {};
        costoTotalActual += (mapF['precio'] as num?)?.toDouble() ?? 0.0;
      }
      costoTotalActual += precio;

      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update({'presupuesto.costo_estimado': costoTotalActual});

      final String tallerId = await _getTallerIdEfectivo(currentData);
      final String folio = currentData['folio']?.toString() ?? widget.docId;
      await NotificationService.registrarNotificacion(
        tallerId: tallerId,
        titulo: 'Nueva falla agregada',
        descripcion:
            'Se añadió un nuevo servicio de "$cat" con asignación a $trabajador a la orden #$folio.',
        tipo: 'falla_agregada',
        tag: 'Órdenes',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '¡Falla agregada y total recalculado con éxito!',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al guardar falla: $e',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingFalla = false);
    }
  }

  // --- MODAL PARA SELECCIONAR ESTATUS ---
  void _mostrarDialogoEstatus(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) {
    final String estatusActual =
        currentData['estado'] ?? currentData['status'] ?? 'Pendiente';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selecciona el nuevo estatus',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),

              _buildOpcionEstatusInteligente(
                context: sheetContext,
                parentContext: context,
                titulo: 'Pendiente',
                icono: Icons.access_time,
                color: Colors.orange,
                currentData: currentData,
                estatusActual: estatusActual,
              ),

              _buildOpcionEstatusInteligente(
                context: sheetContext,
                parentContext: context,
                titulo: 'En reparación',
                icono: Icons.build_outlined,
                color: Colors.blue,
                currentData: currentData,
                estatusActual: estatusActual,
              ),

              _buildOpcionEstatusInteligente(
                context: sheetContext,
                parentContext: context,
                titulo: 'Listo',
                icono: Icons.check_circle_outline,
                color: Colors.green,
                currentData: currentData,
                estatusActual: estatusActual,
              ),

              _buildOpcionEstatusInteligente(
                context: sheetContext,
                parentContext: context,
                titulo: 'Cancelado',
                icono: Icons.cancel_outlined,
                color: Colors.red,
                currentData: currentData,
                estatusActual: estatusActual,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOpcionEstatusInteligente({
    required BuildContext context,
    required BuildContext parentContext,
    required String titulo,
    required IconData icono,
    required Color color,
    required Map<String, dynamic> currentData,
    required String estatusActual,
  }) {
    final bool esActual =
        estatusActual.toLowerCase() == titulo.toLowerCase() ||
        (estatusActual.toLowerCase() == 'listas' &&
            titulo.toLowerCase() == 'listo') ||
        (estatusActual.toLowerCase() == 'cancelada' &&
            titulo.toLowerCase() == 'cancelado');

    bool isBlocked = false;
    String mensajeBloqueo = '';

    if (estatusActual == 'Cancelado' || estatusActual == 'Cancelada') {
      isBlocked = true;
      mensajeBloqueo =
          'La orden está cancelada y ya no se puede modificar su estatus.';
    } else if (esActual) {
      isBlocked = true;
      mensajeBloqueo = 'La orden ya se encuentra en este estatus.';
    } else if (estatusActual == 'Pendiente') {
      if (titulo == 'Listo') {
        isBlocked = true;
        mensajeBloqueo =
            'No se puede pasar de Pendiente a Listo de un jalón. Debe pasar primero por "En reparación".';
      }
    } else if (estatusActual == 'En reparación') {
      if (titulo == 'Pendiente' || titulo == 'Cancelado') {
        isBlocked = true;
        mensajeBloqueo =
            'Una vez en reparación, no se puede regresar a pendiente ni cancelar.';
      }
    } else if (estatusActual == 'Listo' || estatusActual == 'Listas') {
      isBlocked = true;
      mensajeBloqueo =
          'La orden ya está lista; no se puede cambiar de estatus.';
    }

    return Opacity(
      opacity: isBlocked ? 0.4 : 1.0,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icono, color: color, size: 20),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                titulo,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: esActual ? Colors.grey : Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isBlocked) ...[
              const SizedBox(width: 8),
              const Text(
                '(Bloqueado)',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
        onTap: isBlocked
            ? () {
                Navigator.pop(context);
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      mensajeBloqueo,
                      style: const TextStyle(fontSize: 15),
                    ),
                    backgroundColor: Colors.orange,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            : () {
                Navigator.pop(context);
                _actualizarEstadoInFirestore(
                  parentContext,
                  titulo,
                  currentData,
                );
              },
      ),
    );
  }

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
            const CustomHeader(),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: bgLight),
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('ordenes_trabajo')
                      .doc(widget.docId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final Map<String, dynamic> currentData =
                        (snapshot.hasData && snapshot.data!.data() != null)
                        ? snapshot.data!.data() as Map<String, dynamic>
                        : widget.orden;

                    final dynamic fechaFirestore = currentData['fecha_orden'];
                    String fechaTexto = 'Fecha no disponible';

                    if (fechaFirestore != null && fechaFirestore is Timestamp) {
                      final DateTime dt = fechaFirestore.toDate();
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
                      final String mes = meses[dt.month - 1];

                      final int hora = dt.hour > 12
                          ? dt.hour - 12
                          : (dt.hour == 0 ? 12 : dt.hour);
                      final String amPm = dt.hour >= 12 ? 'PM' : 'AM';
                      final String minutos = dt.minute.toString().padLeft(
                        2,
                        '0',
                      );

                      fechaTexto =
                          '${dt.day} $mes ${dt.year} • $hora:$minutos $amPm';
                    } else if (currentData['dateStr'] != null) {
                      fechaTexto = currentData['dateStr'];
                    } else if (widget.orden['dateStr'] != null) {
                      fechaTexto = widget.orden['dateStr'];
                    }

                    final String status =
                        currentData['estado'] ??
                        currentData['status'] ??
                        'Pendiente';

                    Color statusColor = Colors.orange;
                    IconData statusIcon = Icons.access_time;

                    if (status == 'En reparación') {
                      statusColor = Colors.blue;
                      statusIcon = Icons.build_outlined;
                    } else if (status == 'Listo' || status == 'Listas') {
                      statusColor = Colors.green;
                      statusIcon = Icons.check_circle_outline;
                    } else if (status == 'Cancelado' || status == 'Cancelada') {
                      statusColor = Colors.red;
                      statusIcon = Icons.cancel_outlined;
                    }

                    return Column(
                      children: [
                        // BANNER SUPERIOR CON BOTÓN DE REGRESAR
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15.0,
                            vertical: 5.0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () => Navigator.pop(context),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5.0,
                                    vertical: 5.0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: const [
                                            Text(
                                              'Detalle de orden',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Información completa de la orden de trabajo.',
                                              style: TextStyle(
                                                color: Colors.black54,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: statusColor.withValues(
                                                  alpha: 0.3,
                                                ),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  statusIcon,
                                                  size: 14,
                                                  color: statusColor,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  status,
                                                  style: TextStyle(
                                                    color: statusColor,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            fechaTexto,
                                            style: const TextStyle(
                                              color: Colors.black45,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // 1. TARJETA PRINCIPAL
                                _buildOrderHeaderCard(
                                  currentData,
                                  statusColor,
                                  statusIcon,
                                ),
                                const SizedBox(height: 14),

                                // 2. SECCIÓN: CLIENTE
                                _buildSectionHeader(
                                  Icons.person_outline,
                                  'Cliente',
                                ),
                                _buildClienteCard(currentData),
                                const SizedBox(height: 14),

                                // 3. SECCIÓN: VEHÍCULO
                                _buildSectionHeader(
                                  Icons.directions_car_filled_outlined,
                                  'Vehículo',
                                ),
                                _buildVehiculoCard(context, currentData),
                                const SizedBox(height: 14),

                                // 4. SECCIÓN: FALLA REPORTADA
                                _buildSectionHeader(
                                  Icons.chat_bubble_outline,
                                  'Falla reportada por el cliente',
                                ),
                                _buildFallasMultiplesListWithButton(
                                  context,
                                  currentData,
                                  status,
                                ),
                                const SizedBox(height: 14),

                                // 5. SECCIÓN: EVIDENCIAS
                                _buildSectionHeader(
                                  Icons.camera_alt_outlined,
                                  'Evidencias',
                                ),
                                _buildEvidenciasGaleria(context, currentData),
                                const SizedBox(height: 14),

                                // 7. SECCIÓN: LÍNEA DE TIEMPO Y PROGRESO
                                _buildSectionHeader(
                                  Icons.analytics_outlined,
                                  'Estado y progreso',
                                ),
                                _buildTimelineProgress(accentBlue, status),
                                const SizedBox(height: 14),

                                // 8. SECCIÓN: COSTOS
                                _buildSectionHeader(
                                  Icons.attach_money,
                                  'Costos estimados',
                                ),
                                _buildCostosCard(currentData),
                                const SizedBox(height: 14),
                              ],
                            ),
                          ),
                        ),

                        // BARRA DE ACCIONES FIJA INFERIOR (CON RESTRICCIONES DE ESTADO)
                        _buildBottomActionButtons(
                          context,
                          accentBlue,
                          primaryDark,
                          currentData,
                          status,
                        ),
                      ],
                    );
                  },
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
          Icon(icon, size: 18, color: const Color(0xFF002244)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF002244),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderHeaderCard(
    Map<String, dynamic> currentData,
    Color statusColor,
    IconData statusIcon,
  ) {
    final dynamic fechaFirestore = currentData['fecha_orden'];
    String fechaTexto = 'Fecha no disponible';

    if (fechaFirestore != null && fechaFirestore is Timestamp) {
      final DateTime dt = fechaFirestore.toDate();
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
      final String mes = meses[dt.month - 1];
      final int hora = dt.hour > 12
          ? dt.hour - 12
          : (dt.hour == 0 ? 12 : dt.hour);
      final String amPm = dt.hour >= 12 ? 'PM' : 'AM';
      final String minutos = dt.minute.toString().padLeft(2, '0');
      fechaTexto = '${dt.day} $mes ${dt.year} • $hora:$minutos $amPm';
    } else if (currentData['dateStr'] != null) {
      fechaTexto = currentData['dateStr'];
    } else if (widget.orden['dateStr'] != null) {
      fechaTexto = widget.orden['dateStr'];
    }

    final String estatus =
        currentData['estado'] ?? currentData['status'] ?? 'Pendiente';

    final String prioridad = currentData['prioridad_general'] ?? 'Media';
    Color prioridadColor = Colors.blue;
    if (prioridad.toLowerCase() == 'alta') {
      prioridadColor = Colors.orange;
    } else if (prioridad.toLowerCase() == 'urgente') {
      prioridadColor = Colors.red;
    } else if (prioridad.toLowerCase() == 'baja') {
      prioridadColor = Colors.green;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: statusColor.withValues(alpha: 0.1),
            child: Icon(statusIcon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentData['folio'] ?? '#MXH-0000',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Color(0xFF002244),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),

                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        fechaTexto,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        estatus,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: prioridadColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: prioridadColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.flag_outlined,
                            size: 13,
                            color: prioridadColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Prioridad: $prioridad',
                            style: TextStyle(
                              color: prioridadColor,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    FutureBuilder<QuerySnapshot>(
                      future: user != null
                          ? FirebaseFirestore.instance
                                .collection('usuarios')
                                .where('email', isEqualTo: user.email)
                                .limit(1)
                                .get()
                          : null,
                      builder: (context, userSnapshot) {
                        String nombreMostrado = 'Admin';
                        String rolMostrado = 'Administrador';

                        if (userSnapshot.hasData &&
                            userSnapshot.data!.docs.isNotEmpty) {
                          final userData =
                              userSnapshot.data!.docs.first.data()
                                  as Map<String, dynamic>;
                          nombreMostrado =
                              userData['nombre_completo'] ?? 'Admin';
                          rolMostrado = userData['rol'] ?? 'Administrador';
                        } else if (currentData['creado_por'] != null) {
                          nombreMostrado = currentData['creado_por'];
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color.fromARGB(
                                255,
                                42,
                                47,
                                197,
                              ).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            'Creado Por: $nombreMostrado ($rolMostrado)',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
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

  Widget _buildClienteCard(Map<String, dynamic> currentData) {
    final String clientName =
        currentData['cliente_nombre'] ??
        currentData['client'] ??
        'Cliente sin nombre';
    final String initials = clientName.isNotEmpty
        ? clientName
              .trim()
              .split(' ')
              .map((e) => e[0])
              .take(2)
              .join()
              .toUpperCase()
        : 'CL';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.blue.shade50,
            child: Text(
              initials,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  clientName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF002244),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Teléfono: ${currentData['cliente_telefono'] ?? 'Teléfono no registrado'}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehiculoCard(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) {
    final Map<String, dynamic>? vehiculoMap =
        currentData['vehiculo'] as Map<String, dynamic>?;
    final String carText = vehiculoMap != null
        ? '${vehiculoMap['marca']} ${vehiculoMap['modelo']} ${vehiculoMap['anio']}'
        : (currentData['car'] ?? 'Vehículo no especificado');

    final String? fotoUrl = vehiculoMap?['foto_url'];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _mostrarOpcionesFoto(context, currentData),
            child: Stack(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    image: fotoUrl != null && fotoUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(fotoUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: fotoUrl == null || fotoUrl.isEmpty
                      ? const Icon(
                          Icons.directions_car,
                          color: Colors.grey,
                          size: 32,
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0066FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  carText,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF002244),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Toca la imagen para cambiar la foto',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0066FF),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MUESTRA TODAS LAS TARJETAS DE FALLAS Y BLOQUEA SI ESTÁ EN REPARACIÓN, LISTA O CANCELADA ---
  Widget _buildFallasMultiplesListWithButton(
    BuildContext context,
    Map<String, dynamic> currentData,
    String currentStatus,
  ) {
    List<dynamic> fallasMultiples =
        currentData['fallas_multiples'] as List<dynamic>? ?? [];

    if (fallasMultiples.isEmpty && currentData['falla'] != null) {
      fallasMultiples = [currentData['falla']];
    } else if (fallasMultiples.isEmpty &&
        currentData['falla_descripcion'] != null) {
      fallasMultiples = [
        {
          'descripcion': currentData['falla_descripcion'],
          'categoria': 'General',
          'precio': 0.0,
        },
      ];
    }

    final bool enReparacion = currentStatus.toLowerCase() == 'en reparación';
    final bool cancelada = _esOrdenCancelada(currentData);
    final bool lista = _esOrdenLista(currentData);
    final bool bloqueado = enReparacion || cancelada || lista;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (fallasMultiples.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: const Border(
                left: BorderSide(color: Colors.blue, width: 4),
              ),
            ),
            child: const Text(
              'Sin descripción de la falla registrada.',
              style: TextStyle(fontSize: 15, color: Colors.black87),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: fallasMultiples.length,
            itemBuilder: (context, index) {
              final falla =
                  fallasMultiples[index] as Map<String, dynamic>? ?? {};
              final String desc = falla['descripcion'] ?? 'Sin descripción';
              final String categoria = falla['categoria'] ?? 'General';
              final String trabajador =
                  falla['trabajador_asignado'] ?? 'Sin asignar';

              final dynamic precioRaw = falla['precio'];
              final double precio = precioRaw is num
                  ? precioRaw.toDouble()
                  : 0.0;
              final String precioTexto = precio > 0
                  ? ' (\$${precio.toStringAsFixed(2)})'
                  : '';

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(
                    left: BorderSide(color: Colors.blue, width: 4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '$categoria$precioTexto',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF002244),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 16,
                          color: Colors.blueGrey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Asignado a: $trabajador',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.blueGrey,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: () {
            if (cancelada) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'No se pueden agregar fallas porque la orden está cancelada.',
                    style: TextStyle(fontSize: 15),
                  ),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (lista) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'No se pueden agregar fallas porque la orden ya está lista.',
                    style: TextStyle(fontSize: 15),
                  ),
                  backgroundColor: Colors.orange,
                ),
              );
            } else if (enReparacion) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'No se pueden agregar nuevas fallas porque la orden está en reparación.',
                    style: TextStyle(fontSize: 15),
                  ),
                  backgroundColor: Colors.orange,
                ),
              );
            } else {
              _mostrarDialogoAgregarFalla(context, currentData);
            }
          },
          icon: Icon(
            bloqueado ? Icons.lock_outline : Icons.add_circle_outline,
            size: 18,
            color: bloqueado ? Colors.grey : const Color(0xFF0066FF),
          ),
          label: Text(
            'Nueva falla',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: bloqueado ? Colors.grey : const Color(0xFF0066FF),
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  Widget _buildEvidenciasGaleria(
    BuildContext context,
    Map<String, dynamic> currentData,
  ) {
    final List<dynamic> evidenciasList =
        currentData['evidencias'] as List<dynamic>? ?? [];

    return SizedBox(
      height: 95,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: evidenciasList.length + 1,
        itemBuilder: (context, index) {
          if (index < evidenciasList.length) {
            final String fotoUrl = evidenciasList[index].toString();

            return Container(
              width: 100,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: NetworkImage(fotoUrl),
                  fit: BoxFit.cover,
                ),
              ),
            );
          }

          return GestureDetector(
            onTap: () => _mostrarOpcionesEvidencia(context, currentData),
            child: Container(
              width: 100,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF0066FF).withValues(alpha: 0.4),
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: Color(0xFF0066FF),
                    size: 24,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Agregar',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF0066FF),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimelineProgress(Color accentBlue, String currentStatus) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTimelineNode(
            Icons.access_time,
            'Pendiente',
            true,
            currentStatus == 'Pendiente',
            accentBlue,
          ),
          _buildTimelineNode(
            Icons.build_outlined,
            'En rep.',
            currentStatus == 'En reparación' ||
                currentStatus == 'Listo' ||
                currentStatus == 'Listas',
            currentStatus == 'En reparación',
            accentBlue,
          ),
          _buildTimelineNode(
            Icons.check_circle_outline,
            'Listo',
            currentStatus == 'Listo' || currentStatus == 'Listas',
            currentStatus == 'Listo' || currentStatus == 'Listas',
            accentBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(
    IconData icon,
    String label,
    bool isCompleted,
    bool isActive,
    Color accentBlue,
  ) {
    Color nodeColor = isActive
        ? accentBlue
        : (isCompleted ? Colors.green : Colors.grey.shade300);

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
            fontSize: 14,
            fontWeight: isActive || isCompleted
                ? FontWeight.bold
                : FontWeight.normal,
            color: isActive ? accentBlue : const Color(0xFF002244),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildCostosCard(Map<String, dynamic> currentData) {
    final Map<String, dynamic>? presupuesto =
        currentData['presupuesto'] as Map<String, dynamic>?;

    final double rawPrice =
        (presupuesto?['costo_estimado'] as num?)?.toDouble() ??
        (currentData['priceRaw'] as num?)?.toDouble() ??
        0.0;

    final String priceStr =
        currentData['priceStr'] ?? '\$${rawPrice.toStringAsFixed(2)} MXN';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7EE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Total estimado',
            style: TextStyle(
              fontSize: 15,
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            priceStr,
            style: const TextStyle(
              fontSize: 18,
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionButtons(
    BuildContext context,
    Color accentBlue,
    Color primaryDark,
    Map<String, dynamic> currentData,
    String currentStatus,
  ) {
    final bool enReparacion = currentStatus.toLowerCase() == 'en reparación';
    final bool cancelada = _esOrdenCancelada(currentData);
    final bool lista = _esOrdenLista(currentData);
    final bool bloqueadoEdicion = enReparacion || cancelada || lista;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: cancelada
                  ? null
                  : () => _mostrarDialogoEstatus(context, currentData),
              icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
              label: const Text(
                'Actualizar Estatus',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          const SizedBox(width: 8),
          // BOTÓN DE EDITAR ORDEN (BLOQUEADO SI ESTÁ EN REPARACIÓN, LISTA O CANCELADA)
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: bloqueadoEdicion ? Colors.grey : primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: () {
                if (cancelada) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Acción no permitida: la orden está cancelada',
                        style: TextStyle(fontSize: 15),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                } else if (lista) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Acción no permitida: la orden ya está lista',
                        style: TextStyle(fontSize: 15),
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                } else if (enReparacion) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Acción no permitida: la orden ya está en reparación',
                        style: TextStyle(fontSize: 15),
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditarOrden(
                        docId: widget.docId,
                        datosOrden: currentData,
                      ),
                    ),
                  );
                }
              },
              icon: Icon(
                bloqueadoEdicion ? Icons.lock_outline : Icons.edit,
                size: 18,
              ),
              label: const Text(
                'Editar Orden',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // BOTÓN DE REPORTE/IMPRESIÓN (BLOQUEADO SI ESTÁ CANCELADA)
          Tooltip(
            message: cancelada
                ? 'Acción no disponible (Orden cancelada)'
                : 'Ver / Imprimir Reporte',
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cancelada ? Colors.grey : Colors.teal.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                elevation: 0,
              ),
              onPressed: () {
                if (cancelada) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Acción no disponible: no se puede generar reporte de una orden cancelada',
                        style: TextStyle(fontSize: 15),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReporteOrdenView(
                        docId: widget.docId,
                        datosOrden: currentData,
                      ),
                    ),
                  );
                }
              },
              child: const Icon(
                Icons.print_outlined,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
