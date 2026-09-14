import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';

class PerfilView extends StatelessWidget {
  final String tallerId;

  const PerfilView({
    super.key,
    this.tallerId = 'taller_01',
  });

  // --- OBTENER TALLER ID GUARDADO O USAR EL DEL CONSTRUCTOR ---
  Future<String> _getTallerIdEfectivo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('taller_id');
    return (savedId != null && savedId.isNotEmpty) ? savedId : tallerId;
  }

  // --- SELECCIONAR Y SUBIR FOTO DEL TALLER ---
  Future<void> _subirFotoTaller(BuildContext context, ImageSource source, String idActual) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 35,
      maxWidth: 600,
    );

    if (pickedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Guardando foto del taller...', style: TextStyle(fontSize: 15)),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final List<int> imageBytes = await pickedFile.readAsBytes();
      final String base64Image = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

      await FirebaseFirestore.instance
          .collection('talleres')
          .doc(idActual)
          .update({'foto_url': base64Image});

      await NotificationService.registrarNotificacion(
        tallerId: idActual,
        titulo: 'Perfil de taller actualizado',
        descripcion: 'Se actualizó la foto principal del taller.',
        tipo: 'perfil_actualizado',
        tag: 'Perfil',
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Foto del taller actualizada con éxito!', style: TextStyle(fontSize: 15)),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar foto: $e', style: const TextStyle(fontSize: 15)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- 📸 SELECCIONAR Y SUBIR FOTO DE UN TRABAJADOR ---
  Future<void> _subirFotoTrabajador({
    required BuildContext context,
    required ImageSource source,
    required String tallerIdActual,
    required int indexTrabajador,
    required List<dynamic> equipoActual,
  }) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 35,
      maxWidth: 500,
    );

    if (pickedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Guardando foto del trabajador...', style: TextStyle(fontSize: 15)),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final List<int> imageBytes = await pickedFile.readAsBytes();
      final String base64Image = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

      List<dynamic> equipoActualizado = List.from(equipoActual);
      if (indexTrabajador < equipoActualizado.length && equipoActualizado[indexTrabajador] is Map) {
        Map<String, dynamic> trabajadorData = Map<String, dynamic>.from(equipoActualizado[indexTrabajador]);
        trabajadorData['foto_url'] = base64Image;
        equipoActualizado[indexTrabajador] = trabajadorData;

        await FirebaseFirestore.instance
            .collection('talleres')
            .doc(tallerIdActual)
            .update({'equipo': equipoActualizado});

        final String nombreTrabajador = trabajadorData['nombre'] ?? 'integrante';
        await NotificationService.registrarNotificacion(
          tallerId: tallerIdActual,
          titulo: 'Foto de trabajador actualizada',
          descripcion: 'Se actualizó la foto de $nombreTrabajador.',
          tipo: 'equipo_actualizado',
          tag: 'Equipo',
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Foto del trabajador actualizada con éxito!', style: TextStyle(fontSize: 15)),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar foto del trabajador: $e', style: const TextStyle(fontSize: 15)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- MODAL CON LA INFORMACIÓN COMPLETA DEL TALLER Y RESEÑAS DINÁMICAS ---
  void _mostrarDetalleTaller(BuildContext context, Map<String, dynamic> tallerData, String promedioRating, int totalResenas) {
    final String fotoUrl = tallerData['foto_url'] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, controller) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: ListView(
                controller: controller,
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

                  // Encabezado con imagen del taller
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.grey.shade200,
                        image: fotoUrl.isNotEmpty
                            ? (fotoUrl.startsWith('data:image')
                                ? DecorationImage(
                                    image: MemoryImage(base64Decode(fotoUrl.split(',').last)),
                                    fit: BoxFit.cover,
                                  )
                                : DecorationImage(
                                    image: NetworkImage(fotoUrl),
                                    fit: BoxFit.cover,
                                  ))
                            : null,
                      ),
                      child: fotoUrl.isEmpty
                          ? const Icon(Icons.storefront, size: 50, color: Colors.blueGrey)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Nombre del Taller + Verificación
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          tallerData['nombre'] ?? 'Taller MexciHub',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF002244),
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (tallerData['verificado'] == true) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, color: Colors.blue, size: 20),
                      ]
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Calificación Dinámica de las Reseñas
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      Text(
                        ' $promedioRating',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        ' ($totalResenas reseñas)',
                        style: const TextStyle(fontSize: 15, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Detalles Completos
                  _buildModalDetalleItem(
                    Icons.description_outlined,
                    'Descripción',
                    tallerData['descripcion'] ?? 'Sin descripción disponible.',
                  ),
                  _buildModalDetalleItem(
                    Icons.location_on_outlined,
                    'Dirección',
                    tallerData['direccion'] ?? 'Sin dirección asignada.',
                  ),
                  _buildModalDetalleItem(
                    Icons.phone_outlined,
                    'Teléfono de contacto',
                    tallerData['telefono'] ?? 'Sin teléfono registrado.',
                  ),
                  _buildModalDetalleItem(
                    Icons.email_outlined,
                    'Correo electrónico',
                    tallerData['email'] ?? 'Sin correo de contacto.',
                  ),
                  _buildModalDetalleItem(
                    Icons.access_time,
                    'Horario de atención',
                    tallerData['horario'] ?? 'No especificado.',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModalDetalleItem(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF0066FF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 16, color: Color(0xFF002244), fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- ➕ AGREGAR UN NUEVO TRABAJADOR EN FIRESTORE (CON RADIO BUTTONS) ---
  void _mostrarModalAgregarTrabajador(BuildContext context, String tallerIdActual) {
    final TextEditingController nombreController = TextEditingController();
    final TextEditingController rolController = TextEditingController();
    bool isAdmin = false;
    bool isActivo = true;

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
                  const Text(
                    'Agregar Nuevo Trabajador',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF002244),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: nombreController,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Nombre completo',
                      labelStyle: const TextStyle(fontSize: 15),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: rolController,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Rol o Puesto (ej. Mecánico, Especialista)',
                      labelStyle: const TextStyle(fontSize: 15),
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // PREGUNTA ADMIN TIPO RADIO
                  const Text(
                    '¿Es Administrador del taller?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF002244)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Sí', style: TextStyle(fontSize: 14)),
                          value: true,
                          groupValue: isAdmin,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (bool? value) {
                            if (value != null) setModalState(() => isAdmin = value);
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('No', style: TextStyle(fontSize: 14)),
                          value: false,
                          groupValue: isAdmin,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (bool? value) {
                            if (value != null) setModalState(() => isAdmin = value);
                          },
                        ),
                      ),
                    ],
                  ),

                  // PREGUNTA ACTIVO TIPO RADIO
                  const Text(
                    '¿Está activo?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF002244)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Sí', style: TextStyle(fontSize: 14)),
                          value: true,
                          groupValue: isActivo,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (bool? value) {
                            if (value != null) setModalState(() => isActivo = value);
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('No', style: TextStyle(fontSize: 14)),
                          value: false,
                          groupValue: isActivo,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (bool? value) {
                            if (value != null) setModalState(() => isActivo = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final String nombre = nombreController.text.trim();
                        final String rol = rolController.text.trim();

                        if (nombre.isEmpty || rol.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Por favor completa todos los campos.', style: TextStyle(fontSize: 15)),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }

                        final Map<String, dynamic> nuevoTrabajador = {
                          'nombre': nombre,
                          'rol': rol,
                          'is_admin': isAdmin,
                          'activo': isActivo,
                          'foto_url': '',
                        };

                        try {
                          await FirebaseFirestore.instance
                              .collection('talleres')
                              .doc(tallerIdActual)
                              .update({
                            'equipo': FieldValue.arrayUnion([nuevoTrabajador])
                          });

                          await NotificationService.registrarNotificacion(
                            tallerId: tallerIdActual,
                            titulo: 'Nuevo trabajador agregado',
                            descripcion: 'Se integró a $nombre ($rol) al equipo de trabajo.',
                            tipo: 'equipo_nuevo',
                            tag: 'Equipo',
                          );

                          if (context.mounted) {
                            Navigator.pop(sheetContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('¡Trabajador registrado con éxito!', style: TextStyle(fontSize: 15)),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error al registrar trabajador: $e', style: const TextStyle(fontSize: 15)),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      child: const Text(
                        'Guardar Trabajador',
                        style: TextStyle(
                          color: Colors.white,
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

  // --- MODAL PARA EDITAR TRABAJADOR EXISTENTE ---
  void _mostrarModalEditarTrabajador({
    required BuildContext context,
    required Map<String, dynamic> miembro,
    required String tallerIdActual,
    required int indexTrabajador,
    required List<dynamic> equipoActual,
  }) {
    final TextEditingController nombreController = TextEditingController(text: miembro['nombre'] ?? '');
    final TextEditingController rolController = TextEditingController(text: miembro['rol'] ?? '');
    bool isAdmin = miembro['is_admin'] == true || (miembro['rol']?.toString().toLowerCase().contains('admin') ?? false);
    bool isActivo = miembro['activo'] ?? true;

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
                  const Text(
                    'Editar Trabajador',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF002244),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: nombreController,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Nombre completo',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: rolController,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Rol o Puesto (ej. Mecánico, Especialista)',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  const Text('¿Es Administrador del taller?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF002244))),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Sí', style: TextStyle(fontSize: 14)),
                          value: true,
                          groupValue: isAdmin,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (val) => val != null ? setModalState(() => isAdmin = val) : null,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('No', style: TextStyle(fontSize: 14)),
                          value: false,
                          groupValue: isAdmin,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (val) => val != null ? setModalState(() => isAdmin = val) : null,
                        ),
                      ),
                    ],
                  ),

                  const Text('¿Está activo?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF002244))),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Sí', style: TextStyle(fontSize: 14)),
                          value: true,
                          groupValue: isActivo,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (val) => val != null ? setModalState(() => isActivo = val) : null,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('No', style: TextStyle(fontSize: 14)),
                          value: false,
                          groupValue: isActivo,
                          activeColor: const Color(0xFF0066FF),
                          onChanged: (val) => val != null ? setModalState(() => isActivo = val) : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        final String nombre = nombreController.text.trim();
                        final String rol = rolController.text.trim();

                        if (nombre.isEmpty || rol.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Por favor completa todos los campos.', style: TextStyle(fontSize: 15)),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }

                        try {
                          List<dynamic> equipoActualizado = List.from(equipoActual);
                          if (indexTrabajador < equipoActualizado.length) {
                            Map<String, dynamic> actualizado = Map<String, dynamic>.from(equipoActualizado[indexTrabajador]);
                            actualizado['nombre'] = nombre;
                            actualizado['rol'] = rol;
                            actualizado['is_admin'] = isAdmin;
                            actualizado['activo'] = isActivo;
                            equipoActualizado[indexTrabajador] = actualizado;

                            await FirebaseFirestore.instance.collection('talleres').doc(tallerIdActual).update({
                              'equipo': equipoActualizado,
                            });

                            await NotificationService.registrarNotificacion(
                              tallerId: tallerIdActual,
                              titulo: 'Trabajador actualizado',
                              descripcion: 'Se actualizaron los datos de $nombre.',
                              tipo: 'equipo_actualizado',
                              tag: 'Equipo',
                            );

                            if (context.mounted) {
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('¡Trabajador actualizado con éxito!', style: TextStyle(fontSize: 15)), backgroundColor: Colors.green),
                              );
                            }
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error al actualizar: $e', style: const TextStyle(fontSize: 15)), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                      child: const Text('Guardar Cambios', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

  // --- MODAL SELECCIÓN CÁMARA / GALERÍA PARA TRABAJADOR ---
  void _mostrarOpcionesFotoTrabajador({
    required BuildContext context,
    required String tallerIdActual,
    required int indexTrabajador,
    required List<dynamic> equipoActual,
  }) {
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
                'Foto del Trabajador',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text('Tomar foto con la cámara', style: TextStyle(fontSize: 15)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTrabajador(
                    context: context,
                    source: ImageSource.camera,
                    tallerIdActual: tallerIdActual,
                    indexTrabajador: indexTrabajador,
                    equipoActual: equipoActual,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0066FF)),
                title: const Text('Elegir de la galería', style: TextStyle(fontSize: 15)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTrabajador(
                    context: context,
                    source: ImageSource.gallery,
                    tallerIdActual: tallerIdActual,
                    indexTrabajador: indexTrabajador,
                    equipoActual: equipoActual,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- MODAL CÁMARA / GALERÍA PARA EL TALLER ---
  void _mostrarOpcionesFoto(BuildContext context, String idActual) {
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
                'Seleccionar Foto del Taller',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text('Tomar foto con la cámara', style: TextStyle(fontSize: 15)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTaller(context, ImageSource.camera, idActual);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0066FF)),
                title: const Text('Elegir de la galería', style: TextStyle(fontSize: 15)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTaller(context, ImageSource.gallery, idActual);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- MODAL PARA DESPLEGAR LA LISTA DE SERVICIOS ---
  void _mostrarModalServicios(BuildContext context, List<dynamic> serviciosList) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, controller) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Servicios del taller (${serviciosList.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF002244),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 22),
                        onPressed: () => Navigator.pop(modalContext),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 10),
                  Expanded(
                    child: serviciosList.isEmpty
                        ? const Center(
                            child: Text(
                              'No hay servicios registrados en este taller.',
                              style: TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                          )
                        : ListView.separated(
                            controller: controller,
                            itemCount: serviciosList.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = serviciosList[index];
                              if (item is! Map) return const SizedBox.shrink();

                              final String nombre = item['nombre'] ?? 'Servicio sin nombre';
                              final String desc = item['descripcion'] ?? 'Sin descripción';
                              final num precio = item['precio'] ?? 0;
                              final bool activo = item['activo'] ?? true;

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE8F0FE),
                                  child: Icon(
                                    Icons.build_circle_outlined,
                                    color: Color(0xFF0066FF),
                                    size: 24,
                                  ),
                                ),
                                title: Text(
                                  nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xFF002244),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  desc,
                                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '\$$precio',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: activo ? Colors.green.shade50 : Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        activo ? 'Disponible' : 'Inactivo',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: activo ? Colors.green : Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  ],
                                ),
                              );
                            },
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

  // --- MODAL DETALLES TRABAJADOR ---
  void _mostrarDetalleMiembro({
    required BuildContext context,
    required Map<String, dynamic> miembro,
    required String tallerIdActual,
    required int indexTrabajador,
    required List<dynamic> equipoActual,
  }) {
    final String nombre = miembro['nombre'] ?? 'Sin Nombre';
    final String rol = miembro['rol'] ?? 'Mecánico';
    final bool isAdmin = miembro['is_admin'] == true || rol.toLowerCase().contains('admin');
    final bool isActivo = miembro['activo'] ?? true;
    final String fotoUrl = miembro['foto_url'] ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              GestureDetector(
                onTap: () {
                  Navigator.pop(sheetContext);
                  _mostrarOpcionesFotoTrabajador(
                    context: context,
                    tallerIdActual: tallerIdActual,
                    indexTrabajador: indexTrabajador,
                    equipoActual: equipoActual,
                  );
                },
                child: Stack(
                  children: [
                    Container(
                      width: 85,
                      height: 85,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE8F0FE),
                        image: fotoUrl.isNotEmpty
                            ? (fotoUrl.startsWith('data:image')
                                ? DecorationImage(
                                    image: MemoryImage(
                                      base64Decode(fotoUrl.split(',').last),
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : DecorationImage(
                                    image: NetworkImage(fotoUrl),
                                    fit: BoxFit.cover,
                                  ))
                            : null,
                      ),
                      child: fotoUrl.isEmpty
                          ? const Icon(Icons.person, size: 48, color: Color(0xFF0066FF))
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: const Color(0xFF0066FF),
                        child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                nombre,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),

              Text(
                rol,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAdmin ? const Color(0xFFE8F0FE) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isAdmin ? Colors.blue.shade200 : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAdmin ? Icons.admin_panel_settings : Icons.badge_outlined,
                          size: 14,
                          color: isAdmin ? Colors.blue : Colors.grey.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAdmin ? 'Admin' : 'Equipo',
                          style: TextStyle(
                            fontSize: 12,
                            color: isAdmin ? Colors.blue : Colors.grey.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActivo ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isActivo ? Colors.green.shade200 : Colors.red.shade200,
                      ),
                    ),
                    child: Text(
                      isActivo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 12,
                        color: isActivo ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _mostrarModalEditarTrabajador(
                      context: context,
                      miembro: miembro,
                      tallerIdActual: tallerIdActual,
                      indexTrabajador: indexTrabajador,
                      equipoActual: equipoActual,
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar información'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0066FF),
                    side: const BorderSide(color: Color(0xFF0066FF)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);
    const Color bgLight = Color(0xFFF4F7FA);
    const Color accentBlue = Color(0xFF0066FF);

    return FutureBuilder<String>(
      future: _getTallerIdEfectivo(),
      builder: (context, idSnapshot) {
        final String targetTallerId = idSnapshot.data ?? tallerId;

        return Scaffold(
          backgroundColor: primaryDark,
          drawer: const CustomDrawer(),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const CustomHeader(),
                const SizedBox(height: 8),

                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(color: bgLight),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(28),
                        topRight: Radius.circular(28),
                      ),
                      child: StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('talleres')
                            .doc(targetTallerId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          Map<String, dynamic> tallerData = {};
                          if (snapshot.hasData && snapshot.data!.exists) {
                            tallerData = snapshot.data!.data() as Map<String, dynamic>;
                          }

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('resenas')
                                .where('taller_id', isEqualTo: targetTallerId)
                                .snapshots(),
                            builder: (context, resenasSnapshot) {
                              int totalResenas = 0;
                              String promedioRating = '0.0';

                              if (resenasSnapshot.hasData && resenasSnapshot.data!.docs.isNotEmpty) {
                                final docs = resenasSnapshot.data!.docs;
                                totalResenas = docs.length;

                                double sumaRating = 0.0;
                                for (var doc in docs) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  final num calificacion = data['calificacion'] ?? data['rating'] ?? 0;
                                  sumaRating += calificacion.toDouble();
                                }

                                if (totalResenas > 0) {
                                  promedioRating = (sumaRating / totalResenas).toStringAsFixed(1);
                                }
                              } else {
                                promedioRating = (tallerData['rating'] ?? '0.0').toString();
                                totalResenas = (tallerData['resenas_count'] as num?)?.toInt() ?? 0;
                              }

                              return SingleChildScrollView(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: const [
                                            Text(
                                              'Perfil del taller',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Administra la información de tu taller.',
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
                                    ),

                                    _buildMainTallerCard(
                                      context,
                                      tallerData,
                                      targetTallerId,
                                      accentBlue,
                                      primaryDark,
                                      promedioRating,
                                      totalResenas,
                                    ),
                                    const SizedBox(height: 14),

                                    _buildInfoTallerCard(context, tallerData, accentBlue, primaryDark),
                                    const SizedBox(height: 14),

                                    _buildEquipoCard(context, tallerData, targetTallerId, accentBlue, primaryDark),
                                    const SizedBox(height: 14),

                                    _buildPlanCard(tallerData, accentBlue),
                                    const SizedBox(height: 14),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: const CustomBottomBar(currentIndex: 5),
        );
      },
    );
  }

  // --- TARJETA PRINCIPAL DEL TALLER ---
  Widget _buildMainTallerCard(
    BuildContext context,
    Map<String, dynamic> tallerData,
    String idActual,
    Color accentBlue,
    Color primaryDark,
    String promedioRating,
    int totalResenas,
  ) {
    final String fotoUrl = tallerData['foto_url'] ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
          )
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _mostrarOpcionesFoto(context, idActual),
            child: Stack(
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    image: fotoUrl.isNotEmpty
                        ? (fotoUrl.startsWith('data:image')
                            ? DecorationImage(
                                image: MemoryImage(
                                  base64Decode(fotoUrl.split(',').last),
                                ),
                                fit: BoxFit.cover,
                              )
                            : DecorationImage(
                                image: NetworkImage(fotoUrl),
                                fit: BoxFit.cover,
                              ))
                        : null,
                  ),
                  child: fotoUrl.isEmpty
                      ? const Icon(
                          Icons.storefront,
                          size: 45,
                          color: Colors.blueGrey,
                        )
                      : null,
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.camera_alt, size: 12, color: primaryDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _mostrarDetalleTaller(context, tallerData, promedioRating, totalResenas),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tallerData['nombre'] ?? 'Taller MexciHub',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF002244),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (tallerData['verificado'] == true) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified, color: Colors.blue, size: 16),
                      ]
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 15),
                      Text(
                        ' $promedioRating',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        ' ($totalResenas reseñas)',
                        style: const TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildMiniDetailRow(
                    Icons.location_on_outlined,
                    tallerData['direccion'] ?? 'Sin dirección asignada',
                  ),
                  _buildMiniDetailRow(
                    Icons.phone_outlined,
                    tallerData['telefono'] ?? 'Sin teléfono',
                  ),
                  _buildMiniDetailRow(
                    Icons.email_outlined,
                    tallerData['email'] ?? 'Sin correo de contacto',
                  ),
                ],
              ),
            ),
          ),

          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => _mostrarDetalleTaller(context, tallerData, promedioRating, totalResenas),
            child: Row(
              children: [
                Icon(Icons.visibility_outlined, size: 14, color: accentBlue),
                const SizedBox(width: 4),
                Text(
                  'Ver todo',
                  style: TextStyle(
                    fontSize: 13,
                    color: primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniDetailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // --- INFORMACIÓN GENERAL DEL TALLER ---
  Widget _buildInfoTallerCard(BuildContext context, Map<String, dynamic> tallerData, Color accentBlue, Color primaryDark) {
    final dynamic rawServicios = tallerData['servicios_count'];
    List<dynamic> serviciosList = [];
    int totalServicios = 0;

    if (rawServicios is List) {
      serviciosList = rawServicios;
      totalServicios = serviciosList.length;
    } else if (rawServicios is int) {
      totalServicios = rawServicios;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(Icons.business, color: Color(0xFF002244), size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Información del taller',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildInfoRowItem(Icons.badge_outlined, 'Nombre del taller', tallerData['nombre'] ?? 'Taller MexciHub'),
          _buildInfoRowItem(Icons.description_outlined, 'Descripción', tallerData['descripcion'] ?? 'Sin descripción disponible.'),
          _buildInfoRowItem(Icons.access_time, 'Horario de atención', tallerData['horario'] ?? 'No especificado', hasArrow: false),
          _buildInfoRowItem(
            Icons.handyman_outlined, 
            'Servicios', 
            'Ver todos ($totalServicios)', 
            hasArrow: true, 
            colorValue: accentBlue,
            onTap: () => _mostrarModalServicios(context, serviciosList),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRowItem(
    IconData icon, 
    String label, 
    String value, {
    bool hasArrow = false, 
    Color? colorValue,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54), maxLines: 1, overflow: TextOverflow.ellipsis)),
            Expanded(
              child: Text(
                value,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorValue ?? const Color(0xFF002244)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasArrow) const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // --- SECCIÓN DINÁMICA: EQUIPO DE TRABAJO ---
  Widget _buildEquipoCard(
    BuildContext context, 
    Map<String, dynamic> tallerData, 
    String tallerIdActual,
    Color accentBlue, 
    Color primaryDark,
  ) {
    final List<dynamic> equipoList = tallerData['equipo'] as List<dynamic>? ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.people_outlined, color: Color(0xFF002244), size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Equipo de trabajo',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              double itemWidth = (constraints.maxWidth - 24) / 4; 
              if (itemWidth < 70) itemWidth = 70;

              return Wrap(
                spacing: 8,
                runSpacing: 14,
                alignment: WrapAlignment.start,
                children: [
                  ...List.generate(equipoList.length, (index) {
                    final miembro = equipoList[index];
                    if (miembro is! Map) return const SizedBox.shrink();
                    final Map<String, dynamic> dataMiembro = Map<String, dynamic>.from(miembro);
                    final String nombre = dataMiembro['nombre'] ?? 'Sin Nombre';
                    final String rol = dataMiembro['rol'] ?? 'Mecánico';
                    final bool isAdmin = dataMiembro['is_admin'] == true || rol.toLowerCase().contains('admin');
                    final bool isActivo = dataMiembro['activo'] ?? true;
                    final String fotoUrl = dataMiembro['foto_url'] ?? '';

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _mostrarDetalleMiembro(
                        context: context, 
                        miembro: dataMiembro,
                        tallerIdActual: tallerIdActual,
                        indexTrabajador: index,
                        equipoActual: equipoList,
                      ),
                      child: SizedBox(
                        width: itemWidth,
                        child: _buildMiembroAvatar(nombre, rol, isAdmin, isActivo, fotoUrl),
                      ),
                    );
                  }),

                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _mostrarModalAgregarTrabajador(context, tallerIdActual),
                    child: SizedBox(
                      width: itemWidth,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFFE8F0FE),
                            child: Icon(Icons.add, color: accentBlue, size: 22),
                          ),
                          const SizedBox(height: 6),
                          const Text('Agregar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const Text('mecánico', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          )
        ],
      ),
    );
  }

  Widget _buildMiembroAvatar(String nombre, String rol, bool isAdmin, bool isActivo, String fotoUrl) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey.shade200,
                image: fotoUrl.isNotEmpty
                    ? (fotoUrl.startsWith('data:image')
                        ? DecorationImage(
                            image: MemoryImage(base64Decode(fotoUrl.split(',').last)),
                            fit: BoxFit.cover,
                          )
                        : DecorationImage(
                            image: NetworkImage(fotoUrl),
                            fit: BoxFit.cover,
                          ))
                    : null,
              ),
              child: fotoUrl.isEmpty
                  ? const Icon(Icons.person, color: Colors.grey, size: 26)
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isActivo ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          nombre,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: isAdmin ? const Color(0xFFE8F0FE) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            rol,
            style: TextStyle(
              fontSize: 10,
              color: isAdmin ? Colors.blue : Colors.grey.shade700,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        )
      ],
    );
  }

  // --- SECCIÓN DINÁMICA: PLAN Y SUSCRIPCIÓN (SIN BOTÓN) ---
  Widget _buildPlanCard(Map<String, dynamic> tallerData, Color accentBlue) {
    final Map<String, dynamic> planMap = Map<String, dynamic>.from(tallerData['plan'] as Map? ?? {});

    final String planNombre = planMap['nombre'] ?? 'Plan Estándar';
    final String planEstado = planMap['estado'] ?? 'Activo';

    final dynamic rawVencimiento = planMap['fecha_vencimiento'];
    String vencimientoTexto = 'No disponible';

    if (rawVencimiento is Timestamp) {
      final DateTime dt = rawVencimiento.toDate();
      final List<String> meses = [
        'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
        'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
      ];
      vencimientoTexto = '${dt.day} de ${meses[dt.month - 1]} de ${dt.year}';
    } else if (rawVencimiento is String) {
      vencimientoTexto = rawVencimiento;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.workspace_premium_outlined, color: Colors.amber, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Plan y suscripción',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      planNombre,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.purple),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(6)),
                    child: Text(planEstado, style: const TextStyle(color: Colors.purple, fontSize: 12, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Vence el $vencimientoTexto',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          )
        ],
      ),
    );
  }
}