import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class PerfilView extends StatelessWidget {
  final String tallerId;

  const PerfilView({
    super.key,
    this.tallerId = 'taller_01', // Valor de respaldo por defecto
  });

  // --- SUBIR FOTO DEL TALLER EN BASE64 ---
  Future<void> _subirFotoTaller(BuildContext context, ImageSource source) async {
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
            content: Text('Actualizando foto del taller...'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final List<int> imageBytes = await pickedFile.readAsBytes();
      final String base64Image = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

      await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerId)
          .update({'foto_url': base64Image});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Foto del taller actualizada con éxito!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar foto: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- MODAL SELECCIÓN CÁMARA O GALERÍA ---
  void _mostrarOpcionesFotoTaller(BuildContext context) {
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
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002244),
                ),
              ),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text('Tomar foto con la cámara'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTaller(context, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0066FF)),
                title: const Text('Elegir de la galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _subirFotoTaller(context, ImageSource.gallery);
                },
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

    return Scaffold(
      backgroundColor: primaryDark,
      drawer: const CustomDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            const SizedBox(height: 8),

            // CONTENEDOR BLANCO CON STREAMBUILDER EN TIEMPO REAL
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
                        .doc(tallerId) // 👈 Consume dinómicamente el taller logueado
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return Center(
                          child: Text(
                            'No se encontró información para el taller: $tallerId',
                            style: const TextStyle(color: Colors.black54),
                          ),
                        );
                      }

                      final Map<String, dynamic> tallerData =
                          snapshot.data!.data() as Map<String, dynamic>;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0, vertical: 12.0),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Perfil del taller',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Administra la información de tu taller.',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // 1. CARD PRINCIPAL DEL TALLER
                            _buildMainTallerCard(
                              context,
                              tallerData,
                              accentBlue,
                              primaryDark,
                            ),
                            const SizedBox(height: 14),

                            // 2. SECCIÓN: INFORMACIÓN DEL TALLER
                            _buildInfoTallerCard(tallerData, accentBlue, primaryDark),
                            const SizedBox(height: 14),

                            // 3. SECCIÓN: EQUIPO DE TRABAJO
                            _buildEquipoCard(tallerData, accentBlue, primaryDark),
                            const SizedBox(height: 14),

                            // 4. SECCIÓN: PLAN Y SUSCRIPCIÓN
                            _buildPlanCard(tallerData, accentBlue),
                            const SizedBox(height: 14),
                          ],
                        ),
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
  }

  // --- 1. TARJETA PRINCIPAL DEL TALLER ---
  Widget _buildMainTallerCard(
    BuildContext context,
    Map<String, dynamic> tallerData,
    Color accentBlue,
    Color primaryDark,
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
          // Imagen con selector de foto
          GestureDetector(
            onTap: () => _mostrarOpcionesFotoTaller(context),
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

          // Detalles textuales dinámicos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tallerData['nombre'] ?? 'Taller Sin Nombre',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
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
                    const Icon(Icons.star, color: Colors.amber, size: 14),
                    Text(
                      ' ${tallerData['rating'] ?? 5.0}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      ' (${tallerData['resenas_count'] ?? 0} reseñas)',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildMiniDetailRow(
                  Icons.location_on_outlined,
                  tallerData['direccion'] ?? 'Sin dirección especificada',
                ),
                _buildMiniDetailRow(
                  Icons.phone_outlined,
                  tallerData['telefono'] ?? 'Sin teléfono',
                ),
                _buildMiniDetailRow(
                  Icons.email_outlined,
                  tallerData['email'] ?? 'Sin correo',
                ),
              ],
            ),
          ),

          // Botón Editar Perfil
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {},
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 12, color: accentBlue),
                const SizedBox(width: 2),
                Text(
                  'Editar',
                  style: TextStyle(
                    fontSize: 10,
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
          Icon(icon, size: 12, color: Colors.grey),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 10, color: Colors.black54),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // --- 2. INFORMACIÓN COMPLETA DEL TALLER ---
  Widget _buildInfoTallerCard(
    Map<String, dynamic> tallerData,
    Color accentBlue,
    Color primaryDark,
  ) {
    final List<dynamic> especialidades =
        tallerData['especialidades'] as List<dynamic>? ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(Icons.business, color: Color(0xFF002244), size: 16),
              SizedBox(width: 6),
              Text(
                'Información del taller',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF002244),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildInfoRowItem(
            Icons.badge_outlined,
            'Nombre del taller',
            tallerData['nombre'] ?? '',
          ),
          _buildInfoRowItem(
            Icons.description_outlined,
            'Descripción',
            tallerData['descripcion'] ?? 'Sin descripción.',
          ),

          // Especialidades con Badges Dinámicos
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bolt, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                const SizedBox(
                  width: 100,
                  child: Text(
                    'Especialidades',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: especialidades
                        .map((esp) => _buildChip(esp.toString()))
                        .toList(),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: Color.fromARGB(255, 158, 158, 158),
                ),
              ],
            ),
          ),

          _buildInfoRowItem(
            Icons.access_time,
            'Horario de atención',
            tallerData['horario'] ?? 'No especificado',
            hasArrow: true,
          ),
          _buildInfoRowItem(
            Icons.handyman_outlined,
            'Servicios que ofreces',
            'Ver todos (${tallerData['servicios_count'] ?? 0})',
            hasArrow: true,
            colorValue: accentBlue,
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
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorValue ?? const Color(0xFF002244),
              ),
            ),
          ),
          if (hasArrow) const Icon(Icons.chevron_right, size: 14, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9,
          color: Colors.black87,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // --- 3. EQUIPO DE TRABAJO ---
  Widget _buildEquipoCard(
    Map<String, dynamic> tallerData,
    Color accentBlue,
    Color primaryDark,
  ) {
    final List<dynamic> equipoList =
        tallerData['equipo'] as List<dynamic>? ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.people_outlined, color: Color(0xFF002244), size: 16),
              SizedBox(width: 6),
              Text(
                'Equipo de trabajo',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF002244),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 16,
            alignment: WrapAlignment.start,
            children: [
              // Mapeo dinámico de mecánicos/administradores del taller
              ...equipoList.map((miembro) {
                final String nombre = miembro['nombre'] ?? 'Sin Nombre';
                final String rol = miembro['rol'] ?? 'Mecánico';
                final bool isAdmin = miembro['is_admin'] == true;

                return SizedBox(
                  width: 75,
                  child: _buildMiembroAvatar(nombre, rol, isAdmin),
                );
              }),

              // Botón Agregar Mecánico
              SizedBox(
                width: 75,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFFE8F0FE),
                      child: Icon(Icons.add, color: accentBlue, size: 20),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Agregar',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                      maxLines: 1,
                    ),
                    const Text(
                      'mecánico',
                      style: TextStyle(fontSize: 9, color: Colors.grey),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMiembroAvatar(String nombre, String rol, bool isAdmin) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: Colors.grey.shade200,
          child: const Icon(Icons.person, color: Colors.grey),
        ),
        const SizedBox(height: 6),
        Text(
          nombre,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: isAdmin ? const Color(0xFFE8F0FE) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            rol,
            style: TextStyle(
              fontSize: 8,
              color: isAdmin ? Colors.blue : Colors.grey,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        )
      ],
    );
  }

  // --- 4. PLAN Y SUSCRIPCIÓN CON PARSEO SEGURO DE FECHA ---
  Widget _buildPlanCard(Map<String, dynamic> tallerData, Color accentBlue) {
    final Map<String, dynamic>? planMap =
        tallerData['plan'] as Map<String, dynamic>?;

    final String planNombre = planMap?['nombre'] ?? 'Plan Básico';
    final String planEstado = planMap?['estado'] ?? 'Activo';

    // Manejo de Timestamp o String
    final dynamic rawVencimiento = planMap?['fecha_vencimiento'];
    String vencimiento = 'N/A';

    if (rawVencimiento is Timestamp) {
      final DateTime dt = rawVencimiento.toDate();
      final List<String> meses = [
        'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
        'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
      ];
      vencimiento = '${dt.day} de ${meses[dt.month - 1]} de ${dt.year}';
    } else if (rawVencimiento is String) {
      vencimiento = rawVencimiento;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.workspace_premium_outlined, color: Colors.amber, size: 16),
              SizedBox(width: 6),
              Text(
                'Plan y suscripción',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF002244),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        planNombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          planEstado,
                          style: const TextStyle(
                            color: Colors.purple,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Vence el $vencimiento',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {},
                child: Row(
                  children: [
                    Icon(Icons.card_membership_outlined, size: 14, color: accentBlue),
                    const SizedBox(width: 4),
                    const Text(
                      'Administrar suscripción',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF002244),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
            ],
          )
        ],
      ),
    );
  }
}