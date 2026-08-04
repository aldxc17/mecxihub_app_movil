import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';

class EditarOrden extends StatefulWidget {
  final String docId;

  const EditarOrden({
    super.key,
    required this.docId,
  });

  @override
  State<EditarOrden> createState() => _EditarOrdenState();
}

class _EditarOrdenState extends State<EditarOrden> {
  // Constantes de diseño corporativo
  final Color primaryDark = const Color(0xFF002244);
  final Color bgLight = const Color(0xFFF4F7FA);
  final Color accentBlue = const Color(0xFF0066FF);

  // --- FORM KEY PARA VALIDACIONES ---
  final _formKey = GlobalKey<FormState>();

  // Estados de carga
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _ordenOriginal;

  // --- CONTROLADORES PARA CAMPOS DE TEXTO ---
  late TextEditingController _clienteNombreController;
  late TextEditingController _clienteTelefonoController;
  late TextEditingController _clienteEmailController;

  late TextEditingController _placasController;
  late TextEditingController _kmController;

  late TextEditingController _fallaDescripcionController;

  late TextEditingController _costoEstimadoController;
  late TextEditingController _anticipoController;

  late TextEditingController _fechaIngresoController;
  late TextEditingController _fechaEntregaController;

  DateTime? _fechaIngresoDT;
  DateTime? _fechaEntregaDT;

  // --- VARIABLES DE ESTADO PARA SELECCIONES E IMÁGENES ---
  String? _selectedMarca;
  String? _selectedModelo;
  String? _selectedAnio;
  String? _selectedColor;
  String? _selectedCategoria;
  String? _selectedPrioridad;
  String? _selectedEstado;
  String? _selectedMetodoPago;

  String? _fotoVehiculoBase64;
  final List<String> _evidenciasBase64 = [];

  // --- LISTAS DE OPCIONES ---
  final List<String> _marcas = ['Toyota', 'Nissan', 'Honda', 'Ford', 'Chevrolet', 'Volkswagen', 'Otro'];
  final List<String> _modelos = ['Corolla', 'Versa', 'Civic', 'Focus', 'Aveo', 'Jetta', 'Otro'];
  final List<String> _anios = List.generate(27, (index) => (2030 - index).toString());
  final List<String> _colores = ['Blanco', 'Negro', 'Gris', 'Plata', 'Rojo', 'Azul', 'Otro'];
  final List<String> _categorias = ['Frenos', 'Motor', 'Suspensión', 'Eléctrico', 'Afinación', 'Transmisión', 'General'];
  final List<String> _prioridades = ['Baja', 'Media', 'Alta', 'Urgente'];
  final List<String> _estados = ['Pendiente', 'En reparación', 'Listo', 'Cancelado'];
  final List<String> _metodosPago = ['Efectivo', 'Tarjeta de Débito/Crédito', 'Transferencia'];

  @override
  void initState() {
    super.initState();
    _fetchOrdenFromFirestore();
  }

  // --- CONSULTA DIRECTA A FIRESTORE POR ID ---
  Future<void> _fetchOrdenFromFirestore() async {
    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        _ordenOriginal = docSnapshot.data()!;
        _poblarCampos(_ordenOriginal!);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se encontró la orden en la base de datos.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar la orden: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- POBLAR FORMULARIOS CON LA INFORMACIÓN RECUPERADA ---
  void _poblarCampos(Map<String, dynamic> data) {
    final Map<String, dynamic> vehiculo = data['vehiculo'] as Map<String, dynamic>? ?? {};
    final Map<String, dynamic> falla = data['falla'] as Map<String, dynamic>? ?? {};
    final Map<String, dynamic> presupuesto = data['presupuesto'] as Map<String, dynamic>? ?? {};

    // 1. Cliente
    _clienteNombreController = TextEditingController(text: data['cliente_nombre']?.toString() ?? '');
    _clienteTelefonoController = TextEditingController(text: data['cliente_telefono']?.toString() ?? '');
    _clienteEmailController = TextEditingController(text: data['cliente_email']?.toString() ?? '');

    // 2. Vehículo
    _placasController = TextEditingController(text: vehiculo['placas']?.toString() ?? '');
    _kmController = TextEditingController(text: vehiculo['kilometraje']?.toString() ?? '');
    _fotoVehiculoBase64 = vehiculo['foto_url']?.toString();

    // 3. Falla
    _fallaDescripcionController = TextEditingController(text: falla['descripcion']?.toString() ?? '');

    // 4. Presupuesto
    _costoEstimadoController = TextEditingController(text: presupuesto['costo_estimado']?.toString() ?? '');
    _anticipoController = TextEditingController(text: presupuesto['anticipo']?.toString() ?? '');

    // 5. Evidencias
    if (data['evidencias'] is List) {
      _evidenciasBase64.addAll((data['evidencias'] as List).map((e) => e.toString()));
    }

    // --- CARGA DE DROPDOWNS ---
    final String? marcaVal = vehiculo['marca']?.toString();
    if (marcaVal != null && marcaVal.isNotEmpty) {
      if (!_marcas.contains(marcaVal)) _marcas.add(marcaVal);
      _selectedMarca = marcaVal;
    }

    final String? modeloVal = vehiculo['modelo']?.toString();
    if (modeloVal != null && modeloVal.isNotEmpty) {
      if (!_modelos.contains(modeloVal)) _modelos.add(modeloVal);
      _selectedModelo = modeloVal;
    }

    final String? anioVal = vehiculo['anio']?.toString();
    if (anioVal != null && anioVal.isNotEmpty) {
      if (!_anios.contains(anioVal)) _anios.add(anioVal);
      _selectedAnio = anioVal;
    }

    final String? colorVal = vehiculo['color']?.toString();
    if (colorVal != null && colorVal.isNotEmpty) {
      if (!_colores.contains(colorVal)) _colores.add(colorVal);
      _selectedColor = colorVal;
    }

    final String? catVal = falla['categoria']?.toString();
    if (catVal != null && catVal.isNotEmpty) {
      if (!_categorias.contains(catVal)) _categorias.add(catVal);
      _selectedCategoria = catVal;
    }

    final String? prioVal = falla['prioridad']?.toString();
    if (prioVal != null && prioVal.isNotEmpty) {
      final String prioFormateada = prioVal[0].toUpperCase() + prioVal.substring(1).toLowerCase();
      if (!_prioridades.contains(prioFormateada)) _prioridades.add(prioFormateada);
      _selectedPrioridad = prioFormateada;
    }

    final String? estadoVal = data['estado']?.toString();
    if (estadoVal != null && estadoVal.isNotEmpty) {
      if (!_estados.contains(estadoVal)) _estados.add(estadoVal);
      _selectedEstado = estadoVal;
    }

    final String? pagoVal = presupuesto['metodo_pago']?.toString();
    if (pagoVal != null && pagoVal.isNotEmpty) {
      if (!_metodosPago.contains(pagoVal)) _metodosPago.add(pagoVal);
      _selectedMetodoPago = pagoVal;
    }

    // --- FECHAS ---
    if (data['fecha_orden'] is Timestamp) {
      _fechaIngresoDT = (data['fecha_orden'] as Timestamp).toDate();
    }
    if (data['fecha_entrega_estimada'] is Timestamp) {
      _fechaEntregaDT = (data['fecha_entrega_estimada'] as Timestamp).toDate();
    }

    _fechaIngresoController = TextEditingController(
      text: _fechaIngresoDT != null ? "${_fechaIngresoDT!.day}/${_fechaIngresoDT!.month}/${_fechaIngresoDT!.year}" : '',
    );
    _fechaEntregaController = TextEditingController(
      text: _fechaEntregaDT != null ? "${_fechaEntregaDT!.day}/${_fechaEntregaDT!.month}/${_fechaEntregaDT!.year}" : '',
    );
  }

  @override
  void dispose() {
    if (!_isLoading) {
      _clienteNombreController.dispose();
      _clienteTelefonoController.dispose();
      _clienteEmailController.dispose();
      _placasController.dispose();
      _kmController.dispose();
      _fallaDescripcionController.dispose();
      _costoEstimadoController.dispose();
      _anticipoController.dispose();
      _fechaIngresoController.dispose();
      _fechaEntregaController.dispose();
    }
    super.dispose();
  }

  Future<void> _seleccionarFecha(BuildContext context, TextEditingController controller, bool isIngreso) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isIngreso ? (_fechaIngresoDT ?? DateTime.now()) : (_fechaEntregaDT ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isIngreso) {
          _fechaIngresoDT = picked;
        } else {
          _fechaEntregaDT = picked;
        }
        controller.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  Future<void> _capturarFotoVehiculo(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 35, maxWidth: 600);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _fotoVehiculoBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      });
    }
  }

  void _mostrarOpcionesFotoVehiculo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Foto del Vehículo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF002244))),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text('Tomar foto con la cámara'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturarFotoVehiculo(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0066FF)),
                title: const Text('Elegir de la galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturarFotoVehiculo(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _capturarEvidencia(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 35, maxWidth: 600);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _evidenciasBase64.add('data:image/jpeg;base64,${base64Encode(bytes)}');
      });
    }
  }

  void _mostrarOpcionesEvidencia(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Agregar Evidencia', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF002244))),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0066FF)),
                title: const Text('Tomar foto con la cámara'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturarEvidencia(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0066FF)),
                title: const Text('Elegir de la galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturarEvidencia(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- ACTUALIZAR EN FIRESTORE EN ORDENES_TRABAJO ---
  Future<void> _actualizarOrden() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor corrige los errores en el formulario'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedMarca == null || _selectedModelo == null || _selectedAnio == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona Marca, Modelo y Año del vehículo'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final double costoEstimado = double.tryParse(_costoEstimadoController.text.trim()) ?? 0.0;
      final double anticipo = double.tryParse(_anticipoController.text.trim()) ?? 0.0;
      final String nuevoEstado = _selectedEstado ?? 'Pendiente';

      final Map<String, dynamic> datosActualizados = {
        'estado': nuevoEstado,
        'cliente_nombre': _clienteNombreController.text.trim(),
        'cliente_telefono': _clienteTelefonoController.text.trim(),
        'cliente_email': _clienteEmailController.text.trim(),
        'fecha_orden': _fechaIngresoDT != null ? Timestamp.fromDate(_fechaIngresoDT!) : _ordenOriginal?['fecha_orden'],
        'fecha_entrega_estimada': _fechaEntregaDT != null ? Timestamp.fromDate(_fechaEntregaDT!) : _ordenOriginal?['fecha_entrega_estimada'],
        'vehiculo': {
          'marca': _selectedMarca,
          'modelo': _selectedModelo,
          'anio': _selectedAnio,
          'placas': _placasController.text.trim().toUpperCase(),
          'kilometraje': _kmController.text.trim(),
          'color': _selectedColor ?? 'No especificado',
          'foto_url': _fotoVehiculoBase64 ?? '',
        },
        'falla': {
          'descripcion': _fallaDescripcionController.text.trim(),
          'categoria': _selectedCategoria ?? 'General',
          'prioridad': (_selectedPrioridad ?? 'Media').toLowerCase(),
        },
        'presupuesto': {
          'costo_estimado': costoEstimado,
          'anticipo': anticipo,
          'metodo_pago': _selectedMetodoPago ?? 'Efectivo',
        },
        'evidencias': _evidenciasBase64,
      };

      // 1. Actualizar orden en Firestore
      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .doc(widget.docId)
          .update(datosActualizados);

      // 2. 🚀 DISPARAR NOTIFICACIÓN SI CAMBIÓ EL ESTADO DE LA ORDEN
      final String tallerId = _ordenOriginal?['taller_id']?.toString() ?? 'taller_01';
      final String folio = _ordenOriginal?['folio']?.toString() ?? widget.docId;

      await NotificationService.notificarEstadoCambiado(
        tallerId: tallerId,
        folio: folio,
        marca: _selectedMarca ?? '',
        modelo: _selectedModelo ?? '',
        nuevoEstado: nuevoEstado,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Orden actualizada con éxito!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar la orden: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: primaryDark,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final String folioDisplay = _ordenOriginal?['folio'] ?? widget.docId;

    return Scaffold(
      backgroundColor: primaryDark,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            const SizedBox(height: 4),

            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(color: bgLight),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.all(16.0),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12.0, left: 4.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Editar orden $folioDisplay',
                                      style: const TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Modifica los detalles del servicio registrado.',
                                      style: TextStyle(color: Colors.black54, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),

                              // SECCIÓN 1: INFORMACIÓN DEL CLIENTE
                              _buildStepTitle('1', 'Información del cliente'),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      'Nombre *',
                                      'Nombre',
                                      Icons.person_outline,
                                      controller: _clienteNombreController,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        if (value.trim().length < 3) return 'Mín 3 caracteres';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Teléfono *',
                                      '10 dígitos',
                                      Icons.phone_outlined,
                                      controller: _clienteTelefonoController,
                                      keyboardType: TextInputType.phone,
                                      maxLength: 10,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        if (value.trim().length != 10) return '10 dígitos';
                                        if (int.tryParse(value.trim()) == null) return 'Solo números';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Correo',
                                      'Opcional',
                                      Icons.email_outlined,
                                      controller: _clienteEmailController,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (value) {
                                        if (value != null && value.trim().isNotEmpty) {
                                          if (!value.contains('@') || !value.contains('.')) {
                                            return 'Inválido';
                                          }
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // SECCIÓN 2: INFORMACIÓN DEL VEHÍCULO
                              _buildStepTitle('2', 'Información del vehículo'),
                              Row(
                                children: [
                                  Expanded(child: _buildDropdownField('Marca *', _selectedMarca, _marcas, Icons.time_to_leave_outlined, (val) => setState(() => _selectedMarca = val))),
                                  const SizedBox(width: 6),
                                  Expanded(child: _buildDropdownField('Modelo *', _selectedModelo, _modelos, Icons.directions_car_outlined, (val) => setState(() => _selectedModelo = val))),
                                  const SizedBox(width: 6),
                                  Expanded(child: _buildDropdownField('Año *', _selectedAnio, _anios, Icons.calendar_today_outlined, (val) => setState(() => _selectedAnio = val))),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      'Placas *',
                                      'Placas',
                                      Icons.badge_outlined,
                                      controller: _placasController,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        final cleanValue = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
                                        if (cleanValue.length < 5 || cleanValue.length > 8) return '5 a 8 carac.';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'KM *',
                                      'Kilometraje',
                                      Icons.speed_outlined,
                                      controller: _kmController,
                                      suffixText: 'km',
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        if (int.tryParse(value.trim()) == null) return 'Solo números';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(child: _buildDropdownField('Color', _selectedColor, _colores, Icons.color_lens_outlined, (val) => setState(() => _selectedColor = val))),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _mostrarOpcionesFotoVehiculo(context),
                                    child: Container(
                                      width: 70,
                                      height: 70,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: Colors.grey.shade300),
                                        image: _fotoVehiculoBase64 != null && _fotoVehiculoBase64!.isNotEmpty
                                            ? DecorationImage(
                                                image: MemoryImage(base64Decode(_fotoVehiculoBase64!.split(',').last)),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: _fotoVehiculoBase64 == null || _fotoVehiculoBase64!.isEmpty
                                          ? Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.camera_alt, color: accentBlue, size: 20),
                                                const Text('Foto auto', style: TextStyle(fontSize: 8, color: Colors.grey)),
                                              ],
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Toca el recuadro para actualizar la foto principal del vehículo.',
                                      style: TextStyle(fontSize: 11, color: Colors.grey),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // SECCIÓN 3: INFORMACIÓN DE LA FALLA
                              _buildStepTitle('3', 'Información de la falla'),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: _buildTextField(
                                      'Descripción de la falla *',
                                      'Describe el síntoma',
                                      Icons.build_circle_outlined,
                                      controller: _fallaDescripcionController,
                                      maxLines: 1,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        if (value.trim().length < 5) return 'Mín 5 caracteres';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    flex: 1,
                                    child: _buildDropdownField('Categoría *', _selectedCategoria, _categorias, Icons.category_outlined, (val) => setState(() => _selectedCategoria = val)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: _buildDropdownField('Prioridad *', _selectedPrioridad, _prioridades, Icons.error_outline, (val) => setState(() => _selectedPrioridad = val)),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    flex: 1,
                                    child: Container(
                                      height: 44,
                                      margin: const EdgeInsets.only(top: 16),
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          side: BorderSide(color: accentBlue),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onPressed: () {},
                                        icon: Icon(Icons.mic, color: accentBlue, size: 14),
                                        label: Text('Voz', style: TextStyle(color: accentBlue, fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // SECCIÓN 4: ANÁLISIS CON IA (ASISTENTE)
                              _buildStepTitle('4', 'Análisis con IA (asistente)', isIa: true),
                              _buildIaAnalysisBlock(),
                              const SizedBox(height: 24),

                              // SECCIÓN 5: FECHAS Y ESTADO
                              _buildStepTitle('5', 'Fechas y estado'),
                              Row(
                                children: [
                                  Expanded(child: _buildDateField('Ingreso *', _fechaIngresoController, () => _seleccionarFecha(context, _fechaIngresoController, true))),
                                  const SizedBox(width: 6),
                                  Expanded(child: _buildDateField('Entrega estimada *', _fechaEntregaController, () => _seleccionarFecha(context, _fechaEntregaController, false))),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildDropdownField('Estado *', _selectedEstado, _estados, Icons.circle_notifications_outlined, (val) => setState(() => _selectedEstado = val)),
                              const SizedBox(height: 24),

                              // SECCIÓN 6: PRESUPUESTO
                              _buildStepTitle('6', 'Presupuesto'),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      'Costo estimado *',
                                      'Monto',
                                      Icons.attach_money,
                                      controller: _costoEstimadoController,
                                      suffixText: 'MXN',
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        final parsed = double.tryParse(value.trim());
                                        if (parsed == null || parsed < 0) return 'Monto inválido';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Anticipo',
                                      'Monto',
                                      Icons.attach_money,
                                      controller: _anticipoController,
                                      suffixText: 'MXN',
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value != null && value.trim().isNotEmpty) {
                                          final parsed = double.tryParse(value.trim());
                                          if (parsed == null || parsed < 0) return 'Inválido';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildDropdownField('Método de pago', _selectedMetodoPago, _metodosPago, Icons.credit_card_outlined, (val) => setState(() => _selectedMetodoPago = val)),
                              const SizedBox(height: 24),

                              // SECCIÓN 7: EVIDENCIAS FOTOGRÁFICAS
                              _buildStepTitle('7', 'Evidencias fotográficas'),
                              _buildEvidenciasGrid(),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildBottomActionBar(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS AUXILIARES HOMOLOGADOS ---

  Widget _buildStepTitle(String stepNumber, String title, {bool isIa = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 9,
            backgroundColor: isIa ? Colors.purple : accentBlue,
            child: Text(stepNumber, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isIa) ...[
            const SizedBox(width: 2),
            const Icon(Icons.auto_awesome, color: Colors.purple, size: 12),
          ]
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String hint,
    IconData icon, {
    TextEditingController? controller,
    String? suffixText,
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          validator: validator,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            prefixIcon: Icon(icon, size: 16, color: Colors.grey),
            suffixText: suffixText,
            counterText: "",
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
            errorStyle: const TextStyle(fontSize: 10, height: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
    String label,
    String? currentValue,
    List<String> items,
    IconData icon,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Container(
          height: 44,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
          padding: const EdgeInsets.only(left: 6, right: 2),
          child: Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: items.contains(currentValue) ? currentValue : null,
                  hint: const Text('Elegir', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  icon: const Icon(Icons.keyboard_arrow_down, size: 14, color: Colors.grey),
                  decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                  style: const TextStyle(color: Colors.black, fontSize: 12),
                  isExpanded: true,
                  items: items.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(String label, TextEditingController controller, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: AbsorbPointer(
            child: Container(
              height: 44,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Fecha',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // SECCIÓN DE ANÁLISIS CON INTELIGENCIA ARTIFICIAL (IA) — CÓDIGO COMENTADO
  // ===========================================================================
  Widget _buildIaAnalysisBlock() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.purple.shade100),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIaSubColumn('Causas', Icons.blur_on, ['• ───', '• ───', '• ───'], 'Ver más'),
              const SizedBox(width: 6),
              _buildIaSubColumn('Checklist', Icons.check_circle_outline, ['✓ ───', '✓ ───', '✓ ───'], 'Completo', iconColor: Colors.green),
              const SizedBox(width: 6),
              _buildIaSubColumn('Refacciones', Icons.layers_outlined, ['⬡ ───', '⬡ ───', '⬡ ───'], 'Ver todas'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              onPressed: () {
                // TODO: Implementar llamada al servicio de IA utilizando _fallaDescripcionController.text
              },
              icon: const Icon(Icons.auto_awesome, size: 12),
              label: const Text('Analizar nuevamente con IA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildIaSubColumn(String title, IconData icon, List<String> lines, String buttonText, {Color? iconColor}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryDark), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            ...lines.map((line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Text(line, style: TextStyle(fontSize: 12, color: iconColor ?? Colors.grey.shade300)),
                )),
            const SizedBox(height: 8),
            Center(
              child: Text(
                buttonText,
                style: TextStyle(fontSize: 12, color: accentBlue, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            )
          ],
        ),
      ),
    );
  }

  // --- GRID DE EVIDENCIAS FOTOGRÁFICAS DINÁMICO ---
  Widget _buildEvidenciasGrid() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _evidenciasBase64.length + 1,
        itemBuilder: (context, index) {
          if (index < _evidenciasBase64.length) {
            final foto = _evidenciasBase64[index];
            return Container(
              width: 80,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                image: DecorationImage(
                  image: MemoryImage(base64Decode(foto.split(',').last)),
                  fit: BoxFit.cover,
                ),
              ),
            );
          }
          return GestureDetector(
            onTap: () => _mostrarOpcionesEvidencia(context),
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF2F7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accentBlue.withValues(alpha: 0.4)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: accentBlue, size: 18),
                  const SizedBox(height: 2),
                  Text('Agregar', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: accentBlue)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- BARRA INFERIOR DE ACCIONES ---
  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: accentBlue.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _isSaving ? null : () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: _isSaving ? null : _actualizarOrden,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Actualizar orden', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}