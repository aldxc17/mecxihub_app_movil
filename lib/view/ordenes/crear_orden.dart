import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';
import 'package:mecxihub_app_movil/services/voice_dictation_service.dart';

class CrearOrden extends StatefulWidget {
  final String tallerId;

  const CrearOrden({
    super.key,
    this.tallerId = 'taller_01',
  });

  @override
  State<CrearOrden> createState() => _CrearOrdenState();
}

class _CrearOrdenState extends State<CrearOrden> {
  // Constantes de diseño corporativo
  final Color primaryDark = const Color(0xFF002244);
  final Color bgLight = const Color(0xFFF4F7FA);
  final Color accentBlue = const Color(0xFF0066FF);

  // --- FORM KEY PARA VALIDACIONES ---
  final _formKey = GlobalKey<FormState>();

  // --- CONTROLADORES PARA CAMPOS DE TEXTO ---
  final TextEditingController _buscarPlacaController = TextEditingController();
  final TextEditingController _clienteNombreController = TextEditingController();
  final TextEditingController _clienteTelefonoController = TextEditingController();
  final TextEditingController _clienteEmailController = TextEditingController();

  final TextEditingController _placasController = TextEditingController();
  final TextEditingController _kmController = TextEditingController();

  final TextEditingController _fallaDescripcionController = TextEditingController();

  final TextEditingController _costoEstimadoController = TextEditingController();
  final TextEditingController _anticipoController = TextEditingController();

  final TextEditingController _fechaIngresoController = TextEditingController();
  final TextEditingController _fechaEntregaController = TextEditingController();

  // --- FOCUS NODES PARA POSICIONAR EL CURSOR CON LA VOZ ---
  final FocusNode _nombreFocus = FocusNode();
  final FocusNode _telefonoFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _placasFocus = FocusNode();
  final FocusNode _kmFocus = FocusNode();
  final FocusNode _fallaFocus = FocusNode();
  final FocusNode _costoFocus = FocusNode();
  final FocusNode _anticipoFocus = FocusNode();

  // --- SERVICIO Y ESTADO DE DICTADO POR VOZ ---
  final VoiceDictationService _voiceService = VoiceDictationService();
  bool _isListening = false;
  String _textoEscuchadoTemp = '';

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

  bool _isSaving = false;
  bool _isSearchingVehicle = false;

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
    _fechaIngresoDT = DateTime.now();
    _fechaIngresoController.text = "${_fechaIngresoDT!.day}/${_fechaIngresoDT!.month}/${_fechaIngresoDT!.year}";
    _selectedEstado = 'Pendiente';
  }

  @override
  void dispose() {
    _buscarPlacaController.dispose();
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

    _nombreFocus.dispose();
    _telefonoFocus.dispose();
    _emailFocus.dispose();
    _placasFocus.dispose();
    _kmFocus.dispose();
    _fallaFocus.dispose();
    _costoFocus.dispose();
    _anticipoFocus.dispose();
    super.dispose();
  }

  // --- MÉTODOS DE DICTADO POR VOZ CONTINUO MULTICAMPO ---
  void _toggleDictado() async {
    if (_isListening) {
      _voiceService.detener();
      setState(() => _isListening = false);
    } else {
      final ok = await _voiceService.inicializar();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permiso de micrófono denegado'), backgroundColor: Colors.red),
          );
        }
        return;
      }

      setState(() {
        _isListening = true;
        _textoEscuchadoTemp = 'Dictado activo. Di marcas, fallas, fechas, etc...';
      });

      _voiceService.escucharMulticampo(
        onResult: (comandos, textoCompleto) {
          setState(() {
            _textoEscuchadoTemp = textoCompleto;
          });

          for (var cmd in comandos) {
            _aplicarComandoEnTiempoReal(cmd);
          }
        },
        onListeningEnd: () {
          if (mounted) setState(() => _isListening = false);
        },
      );
    }
  }

  void _aplicarComandoEnTiempoReal(ComandoDetectado cmd) {
    setState(() {
      switch (cmd.campo) {
        case CampoComando.nombre:
          _clienteNombreController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_nombreFocus);
          break;
        case CampoComando.telefono:
          _clienteTelefonoController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_telefonoFocus);
          break;
        case CampoComando.email:
          _clienteEmailController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_emailFocus);
          break;
        case CampoComando.placas:
          _placasController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_placasFocus);
          break;
        case CampoComando.kilometraje:
          _kmController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_kmFocus);
          break;
        case CampoComando.marca:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _marcas);
          if (match != null) _selectedMarca = match;
          break;
        case CampoComando.modelo:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _modelos);
          if (match != null) _selectedModelo = match;
          break;
        case CampoComando.anio:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _anios);
          if (match != null) _selectedAnio = match;
          break;
        case CampoComando.color:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _colores);
          if (match != null) _selectedColor = match;
          break;
        case CampoComando.falla:
          _fallaDescripcionController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_fallaFocus);
          break;
        case CampoComando.categoria:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _categorias);
          if (match != null) _selectedCategoria = match;
          break;
        case CampoComando.prioridad:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _prioridades);
          if (match != null) _selectedPrioridad = match;
          break;
        case CampoComando.estado:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _estados);
          if (match != null) _selectedEstado = match;
          break;
        case CampoComando.costo:
          _costoEstimadoController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_costoFocus);
          break;
        case CampoComando.anticipo:
          _anticipoController.text = cmd.valor;
          FocusScope.of(context).requestFocus(_anticipoFocus);
          break;
        case CampoComando.metodoPago:
          final match = VoiceDictationService.buscarCoincidencia(cmd.valor, _metodosPago);
          if (match != null) _selectedMetodoPago = match;
          break;
        case CampoComando.entrega:
          _procesarFechaEntregaDictada(cmd.valor);
          break;
      }
    });
  }

  void _procesarFechaEntregaDictada(String textoFecha) {
    int diasAAgregar = 1; // Por defecto mañana si dice "entrega mañana"
    final t = textoFecha.toLowerCase();
    
    if (t.contains('hoy')) diasAAgregar = 0;
    if (t.contains('pasado mañana')) diasAAgregar = 2;
    if (t.contains('tres días') || t.contains('3 días')) diasAAgregar = 3;
    if (t.contains('una semana') || t.contains('1 semana')) diasAAgregar = 7;

    final nuevaFecha = DateTime.now().add(Duration(days: diasAAgregar));
    _fechaEntregaDT = nuevaFecha;
    _fechaEntregaController.text = "${nuevaFecha.day}/${nuevaFecha.month}/${nuevaFecha.year}";
  }

  Future<String> _getTallerIdEfectivo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('taller_id');
    return (savedId != null && savedId.isNotEmpty) ? savedId : widget.tallerId;
  }

  Future<void> _buscarVehiculoEnSistema(String placaQuery) async {
    if (placaQuery.trim().isEmpty) return;

    setState(() => _isSearchingVehicle = true);

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .where('vehiculo.placas', isEqualTo: placaQuery.trim().toUpperCase())
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data();
        final vehiculoData = data['vehiculo'] as Map<String, dynamic>?;

        setState(() {
          if (vehiculoData != null) {
            _selectedMarca = vehiculoData['marca'];
            _selectedModelo = vehiculoData['modelo'];
            _selectedAnio = vehiculoData['anio'];
            _selectedColor = vehiculoData['color'];
            _fotoVehiculoBase64 = vehiculoData['foto_url'];
            _placasController.text = vehiculoData['placas'] ?? placaQuery.toUpperCase();
            _kmController.text = vehiculoData['kilometraje'] ?? '';
          }
          _clienteNombreController.text = data['cliente_nombre'] ?? '';
          _clienteTelefonoController.text = data['cliente_telefono'] ?? '';
          _clienteEmailController.text = data['cliente_email'] ?? '';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Vehículo encontrado! Se autocompletaron los datos.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _placasController.text = placaQuery.toUpperCase();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vehículo no registrado previamente. Completa los campos.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error en búsqueda: $e');
    } finally {
      if (mounted) setState(() => _isSearchingVehicle = false);
    }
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

  Future<void> _guardarOrden() async {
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
      final String tallerIdEfectivo = await _getTallerIdEfectivo();
      final double costoEstimado = double.tryParse(_costoEstimadoController.text.trim()) ?? 0.0;
      final double anticipo = double.tryParse(_anticipoController.text.trim()) ?? 0.0;

      final String folio = 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      final Map<String, dynamic> nuevaOrden = {
        'taller_id': tallerIdEfectivo,
        'folio': folio,
        'estado': _selectedEstado ?? 'Pendiente',
        'cliente_nombre': _clienteNombreController.text.trim(),
        'cliente_telefono': _clienteTelefonoController.text.trim(),
        'cliente_email': _clienteEmailController.text.trim(),
        'fecha_orden': _fechaIngresoDT != null ? Timestamp.fromDate(_fechaIngresoDT!) : FieldValue.serverTimestamp(),
        'fecha_entrega_estimada': _fechaEntregaDT != null ? Timestamp.fromDate(_fechaEntregaDT!) : null,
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

      await FirebaseFirestore.instance.collection('ordenes_trabajo').add(nuevaOrden);

      await NotificationService.notificarOrdenNueva(
        tallerId: tallerIdEfectivo,
        folio: folio,
        marca: _selectedMarca ?? '',
        modelo: _selectedModelo ?? '',
        clienteNombre: _clienteNombreController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Orden $folio creada y asignada con éxito!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al crear la orden: $e'),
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
                    // BANNER FLOTANTE DE DICTADO POR VOZ
                    if (_isListening)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        color: Colors.red.shade600,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.mic, color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _textoEscuchadoTemp,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white, size: 16),
                              onPressed: _toggleDictado,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            )
                          ],
                        ),
                      ),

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
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'Nueva orden de trabajo',
                                          style: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Registra los detalles del servicio que realizará el taller.',
                                          style: TextStyle(color: Colors.black54, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                    // 🎙️ BOTÓN PRINCIPAL DE DICTADO POR VOZ
                                    IconButton(
                                      onPressed: _toggleDictado,
                                      icon: Icon(
                                        _isListening ? Icons.mic : Icons.mic_none,
                                        color: _isListening ? Colors.red : accentBlue,
                                        size: 26,
                                      ),
                                      tooltip: 'Dictado por voz',
                                    ),
                                  ],
                                ),
                              ),

                              // --- BUSCADOR RÁPIDO SUPERIOR ---
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.blue.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🔍 Búsqueda rápida por Placas',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF002244)),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _buscarPlacaController,
                                            style: const TextStyle(fontSize: 12),
                                            decoration: InputDecoration(
                                              hintText: 'Ingresa placa para autocompletar...',
                                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                                              filled: true,
                                              fillColor: Colors.white,
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                            ),
                                            onSubmitted: (val) => _buscarVehiculoEnSistema(val),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          height: 38,
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: accentBlue,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              elevation: 0,
                                            ),
                                            onPressed: _isSearchingVehicle ? null : () => _buscarVehiculoEnSistema(_buscarPlacaController.text),
                                            child: _isSearchingVehicle
                                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                                : const Text('Buscar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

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
                                      focusNode: _nombreFocus,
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
                                      focusNode: _telefonoFocus,
                                      keyboardType: TextInputType.phone,
                                      maxLength: 10,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        if (value.trim().length != 10) return 'Deben ser 10 dígitos';
                                        if (int.tryParse(value.trim()) == null) return 'Solo números';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Correo',
                                      'Correo opcional',
                                      Icons.email_outlined,
                                      controller: _clienteEmailController,
                                      focusNode: _emailFocus,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (value) {
                                        if (value != null && value.trim().isNotEmpty) {
                                          if (!value.contains('@') || !value.contains('.')) {
                                            return 'Correo inválido';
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
                                      focusNode: _placasFocus,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return 'Requerido';
                                        final cleanValue = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
                                        if (cleanValue.length < 5 || cleanValue.length > 8) return 'De 5 a 8 caracteres';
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
                                      focusNode: _kmFocus,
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
                                        image: _fotoVehiculoBase64 != null
                                            ? DecorationImage(
                                                image: MemoryImage(base64Decode(_fotoVehiculoBase64!.split(',').last)),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: _fotoVehiculoBase64 == null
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
                                      'Toca el recuadro para adjuntar la foto principal del vehículo recibido.',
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
                                      focusNode: _fallaFocus,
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
                                          backgroundColor: _isListening ? Colors.red.shade50 : Colors.transparent,
                                          side: BorderSide(color: _isListening ? Colors.red : accentBlue),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onPressed: _toggleDictado,
                                        icon: Icon(_isListening ? Icons.mic : Icons.mic_none, color: _isListening ? Colors.red : accentBlue, size: 14),
                                        label: Text(_isListening ? 'Escuchando' : 'Voz', style: TextStyle(color: _isListening ? Colors.red : accentBlue, fontSize: 11, fontWeight: FontWeight.bold)),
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
                                      focusNode: _costoFocus,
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
                                      focusNode: _anticipoFocus,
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
    FocusNode? focusNode,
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
          focusNode: focusNode,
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
                  value: currentValue,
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
              onPressed: () {},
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
              onPressed: _isSaving ? null : _guardarOrden,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Guardar orden', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}