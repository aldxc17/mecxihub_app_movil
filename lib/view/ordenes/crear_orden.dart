import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';
import 'package:mecxihub_app_movil/services/voice_dictation_service.dart';

// --- CLASE AUXILIAR PARA GESTIONAR MÚLTIPLES FALLAS (INCLUYE PRECIO INDIVIDUAL Y TRABAJADOR) ---
class FallaItem {
  final TextEditingController descripcionController = TextEditingController();
  final TextEditingController precioController = TextEditingController(
    text: '',
  );
  String? categoria;
  double precioServicio;
  String? trabajadorAsignado;

  FallaItem({
    this.categoria,
    this.precioServicio = 0.0,
    this.trabajadorAsignado,
  }) {
    if (precioServicio > 0) {
      precioController.text = precioServicio.toStringAsFixed(2);
    }
  }

  void dispose() {
    descripcionController.dispose();
    precioController.dispose();
  }
}

class CrearOrden extends StatefulWidget {
  final String tallerId;

  const CrearOrden({super.key, this.tallerId = 'taller_01'});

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
  final TextEditingController _clienteNombreController =
      TextEditingController();
  final TextEditingController _clienteTelefonoController =
      TextEditingController();
  final TextEditingController _clienteEmailController = TextEditingController();

  final TextEditingController _placasController = TextEditingController();
  final TextEditingController _kmController = TextEditingController();

  // CONTROLLERS PARA MARCA, MODELO Y COLOR LIBRES
  final TextEditingController _marcaController = TextEditingController();
  final TextEditingController _modeloController = TextEditingController();
  final TextEditingController _colorController = TextEditingController();

  final TextEditingController _costoEstimadoController =
      TextEditingController();
  final TextEditingController _anticipoController = TextEditingController();

  final TextEditingController _fechaIngresoController = TextEditingController();
  final TextEditingController _fechaEntregaController = TextEditingController();

  // --- LISTAS DINÁMICA DE FALLAS, SERVICIOS Y EQUIPO DESDE FIRESTORE ---
  final List<FallaItem> _fallasLista = [];
  List<Map<String, dynamic>> _serviciosTaller = [];
  List<String> _equipoTaller = [];
  bool _isLoadingServicios = true;

  // Índice activo actual para el dictado por voz y control de tarjetas
  int _fallaActivaIndex = 0;

  // --- FOCUS NODES PARA POSICIONAR EL CURSOR CON LA VOZ ---
  final FocusNode _nombreFocus = FocusNode();
  final FocusNode _telefonoFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _placasFocus = FocusNode();
  final FocusNode _kmFocus = FocusNode();
  final FocusNode _costoFocus = FocusNode();
  final FocusNode _anticipoFocus = FocusNode();

  // --- SERVICIO Y ESTADO DE DICTADO POR VOZ ---
  final VoiceDictationService _voiceService = VoiceDictationService();
  bool _isListening = false;
  String _textoEscuchadoTemp = '';

  DateTime? _fechaIngresoDT;
  DateTime? _fechaEntregaDT;

  // --- VARIABLES DE ESTADO PARA SELECCIONES E IMÁGENES ---
  String? _selectedAnio;
  String? _selectedPrioridad;
  String? _selectedMetodoPago;

  String? _fotoVehiculoUrl;
  final List<String> _evidenciasUrls = [];

  bool _isSaving = false;
  bool _isSearchingVehicle = false;

  // --- LISTAS FIJAS ---
  final List<String> _anios = List.generate(
    27,
    (index) => (2030 - index).toString(),
  );
  final List<String> _prioridades = ['Baja', 'Media', 'Alta', 'Urgente'];
  final List<String> _metodosPago = [
    'Efectivo',
    'Tarjeta de Débito/Crédito',
    'Transferencia',
  ];

  @override
  void initState() {
    super.initState();
    _fechaIngresoDT = DateTime.now();
    _fechaIngresoController.text =
        "${_fechaIngresoDT!.day}/${_fechaIngresoDT!.month}/${_fechaIngresoDT!.year}";
    _selectedPrioridad = 'Media';

    _cargarServiciosTaller();
  }

  // --- 🛠️ HELPER PARA EXTRAER UN VALOR NUMÉRICO SEGURO DE UN PRECIO TIPO STRING/RANGO ---
  double _parsePrecioString(dynamic precioRaw) {
    if (precioRaw == null) return 0.0;
    String precioStr = precioRaw.toString().trim();

    if (precioStr.contains('-')) {
      precioStr = precioStr.split('-').first.trim();
    }

    precioStr = precioStr.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(precioStr) ?? 0.0;
  }

  // --- CARGAR SERVICIOS Y EQUIPO DESDE LA SUBCOLECCIÓN 'personal' Y 'talleres' ---
  Future<void> _cargarServiciosTaller() async {
    try {
      final String tallerIdEfectivo = await _getTallerIdEfectivo();

      final docSnapshot = await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerIdEfectivo)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        final data = docSnapshot.data() as Map<String, dynamic>;

        if (data['servicios_count'] != null &&
            data['servicios_count'] is List) {
          final List<dynamic> rawList = data['servicios_count'];

          final List<Map<String, dynamic>> serviciosActivos = rawList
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

          _serviciosTaller = serviciosActivos;
        }
      }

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

      setState(() {
        _equipoTaller = nombresPersonal;
        _isLoadingServicios = false;
      });
    } catch (e) {
      debugPrint('Error cargando datos del taller: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingServicios = false);
        if (_fallasLista.isEmpty) {
          _agregarFalla();
        }
      }
    }
  }

  void _agregarFalla() {
    setState(() {
      _fallasLista.add(
        FallaItem(
          categoria: null,
          precioServicio: 0.0,
          trabajadorAsignado: null,
        ),
      );
      _fallaActivaIndex = _fallasLista.length - 1;
      _calcularCostoTotal();
    });
  }

  void _eliminarFalla(int index) {
    if (_fallasLista.length > 1) {
      setState(() {
        _fallasLista[index].dispose();
        _fallasLista.removeAt(index);
        if (_fallaActivaIndex >= _fallasLista.length) {
          _fallaActivaIndex = _fallasLista.length - 1;
        }
        _calcularCostoTotal();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debe registrar al menos una falla o síntoma',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  // --- 🧮 CÁLCULO AUTOMÁTICO DEL COSTO ACUMULADO ---
  void _calcularCostoTotal() {
    double total = 0.0;
    for (var falla in _fallasLista) {
      total += falla.precioServicio;
    }
    _costoEstimadoController.text = total.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _buscarPlacaController.dispose();
    _clienteNombreController.dispose();
    _clienteTelefonoController.dispose();
    _clienteEmailController.dispose();
    _placasController.dispose();
    _kmController.dispose();
    _marcaController.dispose();
    _modeloController.dispose();
    _colorController.dispose();
    _costoEstimadoController.dispose();
    _anticipoController.dispose();
    _fechaIngresoController.dispose();
    _fechaEntregaController.dispose();

    for (var f in _fallasLista) {
      f.dispose();
    }

    _nombreFocus.dispose();
    _telefonoFocus.dispose();
    _emailFocus.dispose();
    _placasFocus.dispose();
    _kmFocus.dispose();
    _costoFocus.dispose();
    _anticipoFocus.dispose();
    super.dispose();
  }

  void _toggleDictado() async {
    if (_isListening) {
      _voiceService.detener();
      setState(() => _isListening = false);
    } else {
      final ok = await _voiceService.inicializar();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Permiso de micrófono denegado',
                style: TextStyle(fontSize: 15),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() {
        _isListening = true;
        _textoEscuchadoTemp =
            'Dictado activo. Di "nueva falla", "falla 2", etc...';
      });

      _voiceService.escucharMulticampo(
        onResult: (comandos, textoCompleto) {
          setState(() {
            _textoEscuchadoTemp = textoCompleto;
          });

          _interpretarComandosVozFallas(textoCompleto);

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

  void _interpretarComandosVozFallas(String textoCompleto) {
    final t = textoCompleto.toLowerCase();

    if (t.contains('nueva falla')) {
      if (_fallasLista.isEmpty ||
          _fallasLista.last.descripcionController.text.trim().isNotEmpty) {
        _agregarFalla();
      }
    }

    for (int i = 1; i <= 10; i++) {
      if (t.contains('falla $i') || t.contains('falla número $i')) {
        final indiceReal = i - 1;
        if (indiceReal < _fallasLista.length) {
          if (_fallaActivaIndex != indiceReal) {
            setState(() {
              _fallaActivaIndex = indiceReal;
            });
          }
        }
      }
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
          _marcaController.text = cmd.valor;
          break;
        case CampoComando.modelo:
          _modeloController.text = cmd.valor;
          break;
        case CampoComando.anio:
          final match = VoiceDictationService.buscarCoincidencia(
            cmd.valor,
            _anios,
          );
          if (match != null) _selectedAnio = match;
          break;
        case CampoComando.color:
          _colorController.text = cmd.valor;
          break;
        case CampoComando.falla:
          if (_fallasLista.isNotEmpty) {
            if (_fallaActivaIndex >= _fallasLista.length)
              _fallaActivaIndex = _fallasLista.length - 1;
            _fallasLista[_fallaActivaIndex].descripcionController.text =
                cmd.valor;
          }
          break;
        case CampoComando.categoria:
          final nombresServicios = _serviciosTaller
              .map((s) => s['nombre'].toString())
              .toList();
          final match = VoiceDictationService.buscarCoincidencia(
            cmd.valor,
            nombresServicios,
          );
          if (match != null && _fallasLista.isNotEmpty) {
            if (_fallaActivaIndex >= _fallasLista.length)
              _fallaActivaIndex = _fallasLista.length - 1;
            _fallasLista[_fallaActivaIndex].categoria = match;
            final servicioEncontrado = _serviciosTaller.firstWhere(
              (s) => s['nombre'] == match,
              orElse: () => {},
            );
            if (servicioEncontrado.isNotEmpty) {
              final double precioSrv = _parsePrecioString(
                servicioEncontrado['precio'],
              );
              _fallasLista[_fallaActivaIndex].precioServicio = precioSrv;
              _fallasLista[_fallaActivaIndex].precioController.text =
                  precioSrv > 0 ? precioSrv.toStringAsFixed(2) : '';
              _calcularCostoTotal();
            }
          }
          break;
        case CampoComando.prioridad:
          final match = VoiceDictationService.buscarCoincidencia(
            cmd.valor,
            _prioridades,
          );
          if (match != null) _selectedPrioridad = match;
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
          final match = VoiceDictationService.buscarCoincidencia(
            cmd.valor,
            _metodosPago,
          );
          if (match != null) _selectedMetodoPago = match;
          break;
        case CampoComando.entrega:
          _procesarFechaEntregaDictada(cmd.valor);
          break;
        default:
          break;
      }
    });
  }

  void _procesarFechaEntregaDictada(String textoFecha) {
    int diasAAgregar = 1;
    final t = textoFecha.toLowerCase();

    if (t.contains('hoy')) diasAAgregar = 0;
    if (t.contains('pasado mañana')) diasAAgregar = 2;
    if (t.contains('tres días') || t.contains('3 días')) diasAAgregar = 3;
    if (t.contains('una semana') || t.contains('1 semana')) diasAAgregar = 7;

    final nuevaFecha = DateTime.now().add(Duration(days: diasAAgregar));
    _fechaEntregaDT = nuevaFecha;
    _fechaEntregaController.text =
        "${nuevaFecha.day}/${nuevaFecha.month}/${nuevaFecha.year}";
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
            _marcaController.text = vehiculoData['marca'] ?? '';
            _modeloController.text = vehiculoData['modelo'] ?? '';
            _selectedAnio = vehiculoData['anio']?.toString();
            _colorController.text = vehiculoData['color'] ?? '';
            _placasController.text =
                vehiculoData['placas'] ?? placaQuery.toUpperCase();
            _kmController.text = vehiculoData['kilometraje']?.toString() ?? '';
            _fotoVehiculoUrl = vehiculoData['foto_url'];
          }
          _clienteNombreController.text = data['cliente_nombre'] ?? '';
          _clienteTelefonoController.text = data['cliente_telefono'] ?? '';
          _clienteEmailController.text = data['cliente_email'] ?? '';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '¡Vehículo encontrado! Se autocompletaron los datos.',
                style: TextStyle(fontSize: 15),
              ),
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
              content: Text(
                'Vehículo no registrado previamente. Completa los campos.',
                style: TextStyle(fontSize: 15),
              ),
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

  Future<void> _seleccionarFecha(
    BuildContext context,
    TextEditingController controller,
    bool isIngreso, {
    bool esFechaEntrega = false,
  }) async {
    final DateTime hoy = DateTime.now();
    final DateTime fechaActualLimpia = DateTime(hoy.year, hoy.month, hoy.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: esFechaEntrega
          ? (_fechaEntregaDT ?? fechaActualLimpia)
          : (_fechaIngresoDT ?? fechaActualLimpia),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      firstDate: fechaActualLimpia,
      lastDate: esFechaEntrega ? DateTime(2030) : fechaActualLimpia,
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

  // --- SUBIR FOTO DEL VEHÍCULO A FIREBASE STORAGE ---
  Future<void> _capturarFotoVehiculo(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 800,
    );
    if (image == null) return;

    try {
      final List<int> imageBytes = await image.readAsBytes();
      final String tallerId = await _getTallerIdEfectivo();
      final String tempOrdenId =
          'temp_${DateTime.now().millisecondsSinceEpoch}';

      final Reference ref = FirebaseStorage.instance.ref().child(
        'talleres/$tallerId/ordenes/$tempOrdenId/vehiculo_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final UploadTask uploadTask = ref.putData(
        Uint8List.fromList(imageBytes),
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _fotoVehiculoUrl = downloadUrl;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al subir foto del vehículo: $e',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _mostrarOpcionesFotoVehiculo(BuildContext context) {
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
                'Foto del Vehículo',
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
                  _capturarFotoVehiculo(ImageSource.camera);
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
                  _capturarFotoVehiculo(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- SUBIR FOTO DE EVIDENCIA A FIREBASE STORAGE ---
  Future<void> _capturarEvidencia(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 800,
    );
    if (image == null) return;

    try {
      final List<int> imageBytes = await image.readAsBytes();
      final String tallerId = await _getTallerIdEfectivo();
      final String tempOrdenId =
          'temp_${DateTime.now().millisecondsSinceEpoch}';

      final Reference ref = FirebaseStorage.instance.ref().child(
        'talleres/$tallerId/ordenes/$tempOrdenId/evidencias/evidencia_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final UploadTask uploadTask = ref.putData(
        Uint8List.fromList(imageBytes),
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _evidenciasUrls.add(downloadUrl);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al subir evidencia: $e',
              style: TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _mostrarOpcionesEvidencia(BuildContext context) {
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
                'Agregar Evidencia',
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
                  _capturarEvidencia(ImageSource.camera);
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
          content: Text(
            'Por favor corrige los errores en el formulario',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final double costoEstimado =
        double.tryParse(_costoEstimadoController.text.trim()) ?? 0.0;
    final double anticipo =
        double.tryParse(_anticipoController.text.trim()) ?? 0.0;

    // VALIDACIONES ESTRICTAS DE ANTICIPO
    if (anticipo <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El anticipo no puede ser menor o igual a 0',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (anticipo > costoEstimado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El anticipo no puede ser mayor al costo estimado',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_marcaController.text.trim().isEmpty ||
        _modeloController.text.trim().isEmpty ||
        _selectedAnio == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa Marca, Modelo y Año del vehículo',
            style: TextStyle(fontSize: 15),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    for (int i = 0; i < _fallasLista.length; i++) {
      if (_fallasLista[i].categoria == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Selecciona un servicio para la Falla #${i + 1}',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final String tallerIdEfectivo = await _getTallerIdEfectivo();
      final String folio =
          'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      final List<Map<String, dynamic>> fallasMapeadas = _fallasLista
          .map(
            (f) => {
              'descripcion': f.descripcionController.text.trim(),
              'categoria': f.categoria ?? 'General',
              'prioridad': (_selectedPrioridad ?? 'Media').toLowerCase(),
              'precio': f.precioServicio,
              'trabajador_asignado': f.trabajadorAsignado ?? 'Sin asignar',
            },
          )
          .toList();

      final Map<String, dynamic> nuevaOrden = {
        'taller_id': tallerIdEfectivo,
        'folio': folio,
        'estado': 'Pendiente',
        'prioridad_general': _selectedPrioridad ?? 'Media',
        'cliente_nombre': _clienteNombreController.text.trim(),
        'cliente_telefono': _clienteTelefonoController.text.trim(),
        'cliente_email': _clienteEmailController.text.trim(),
        'fecha_orden': _fechaIngresoDT != null
            ? Timestamp.fromDate(_fechaIngresoDT!)
            : FieldValue.serverTimestamp(),
        'fecha_entrega_estimada': _fechaEntregaDT != null
            ? Timestamp.fromDate(_fechaEntregaDT!)
            : null,
        'vehiculo': {
          'marca': _marcaController.text.trim(),
          'modelo': _modeloController.text.trim(),
          'anio': _selectedAnio,
          'placas': _placasController.text.trim().toUpperCase(),
          'kilometraje': _kmController.text.trim(),
          'color': _colorController.text.trim().isEmpty
              ? 'No especificado'
              : _colorController.text.trim(),
          'foto_url': _fotoVehiculoUrl ?? '',
        },
        'falla': fallasMapeadas.isNotEmpty ? fallasMapeadas.first : {},
        'fallas_multiples': fallasMapeadas,
        'presupuesto': {
          'costo_estimado': costoEstimado,
          'anticipo': anticipo,
          'metodo_pago': _selectedMetodoPago ?? 'Efectivo',
        },
        'evidencias': _evidenciasUrls,
      };

      await FirebaseFirestore.instance
          .collection('ordenes_trabajo')
          .add(nuevaOrden);

      await NotificationService.notificarOrdenNueva(
        tallerId: tallerIdEfectivo,
        folio: folio,
        marca: _marcaController.text.trim(),
        modelo: _modeloController.text.trim(),
        clienteNombre: _clienteNombreController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '¡Orden $folio creada y asignada con éxito!',
              style: const TextStyle(fontSize: 15),
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al crear la orden: $e',
              style: const TextStyle(fontSize: 15),
            ),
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
                    if (_isListening)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        color: Colors.red.shade600,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.mic,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "$_textoEscuchadoTemp (Editando Falla #${_fallaActivaIndex + 1})",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                              onPressed: _toggleDictado,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),

                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.all(16.0),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 12.0,
                                  left: 4.0,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Nueva orden de trabajo',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Registra los detalles del servicio que realizará el taller.',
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
                                    const SizedBox(width: 8),
                                    IconButton(
                                      onPressed: _toggleDictado,
                                      icon: Icon(
                                        _isListening
                                            ? Icons.mic
                                            : Icons.mic_none,
                                        color: _isListening
                                            ? Colors.red
                                            : accentBlue,
                                        size: 28,
                                      ),
                                      tooltip: 'Dictado por voz',
                                    ),
                                  ],
                                ),
                              ),

                              // --- BUSCADOR RÁPIDO SUPERIOR ---
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🔍 Búsqueda rápida por Placas',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF002244),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _buscarPlacaController,
                                            style: const TextStyle(
                                              fontSize: 15,
                                            ),
                                            decoration: InputDecoration(
                                              hintText:
                                                  'Ingresa placa para autocompletar...',
                                              hintStyle: TextStyle(
                                                color: Colors.grey.shade400,
                                                fontSize: 15,
                                              ),
                                              filled: true,
                                              fillColor: Colors.white,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 10,
                                                  ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                            onSubmitted: (val) =>
                                                _buscarVehiculoEnSistema(val),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          height: 42,
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: accentBlue,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              elevation: 0,
                                            ),
                                            onPressed: _isSearchingVehicle
                                                ? null
                                                : () =>
                                                      _buscarVehiculoEnSistema(
                                                        _buscarPlacaController
                                                            .text,
                                                      ),
                                            child: _isSearchingVehicle
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: Colors.white,
                                                          strokeWidth: 2,
                                                        ),
                                                  )
                                                : const Text(
                                                    'Buscar',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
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
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        if (value.trim().length < 3)
                                          return 'Mín 3 caracteres';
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
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        if (value.trim().length != 10)
                                          return 'Deben ser 10 dígitos';
                                        if (int.tryParse(value.trim()) == null)
                                          return 'Solo números';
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
                                      focusNode: _emailFocus,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (value) {
                                        if (value != null &&
                                            value.trim().isNotEmpty) {
                                          if (!value.contains('@') ||
                                              !value.contains('.')) {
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
                                  Expanded(
                                    child: _buildTextField(
                                      'Marca *',
                                      'Ej. Toyota',
                                      Icons.time_to_leave_outlined,
                                      controller: _marcaController,
                                      validator: (val) =>
                                          val == null || val.trim().isEmpty
                                          ? 'Requerido'
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Modelo *',
                                      'Ej. Corolla',
                                      Icons.directions_car_outlined,
                                      controller: _modeloController,
                                      validator: (val) =>
                                          val == null || val.trim().isEmpty
                                          ? 'Requerido'
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildDropdownField(
                                      'Año *',
                                      _selectedAnio,
                                      _anios,
                                      Icons.calendar_today_outlined,
                                      (val) =>
                                          setState(() => _selectedAnio = val),
                                    ),
                                  ),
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
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        final cleanValue = value
                                            .trim()
                                            .replaceAll(
                                              RegExp(r'[^a-zA-Z0-9]'),
                                              '',
                                            );
                                        if (cleanValue.length < 5 ||
                                            cleanValue.length > 8)
                                          return 'De 5 a 8 chars';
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
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        if (int.tryParse(value.trim()) == null)
                                          return 'Solo números';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Color',
                                      'Ej. Rojo',
                                      Icons.color_lens_outlined,
                                      controller: _colorController,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () =>
                                        _mostrarOpcionesFotoVehiculo(context),
                                    child: Container(
                                      width: 75,
                                      height: 75,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: Colors.grey.shade300,
                                        ),
                                        image:
                                            _fotoVehiculoUrl != null &&
                                                _fotoVehiculoUrl!.isNotEmpty
                                            ? DecorationImage(
                                                image: NetworkImage(
                                                  _fotoVehiculoUrl!,
                                                ),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child:
                                          _fotoVehiculoUrl == null ||
                                              _fotoVehiculoUrl!.isEmpty
                                          ? Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.camera_alt,
                                                  color: accentBlue,
                                                  size: 22,
                                                ),
                                                const Text(
                                                  'Foto auto',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Toca el recuadro para adjuntar la foto principal del vehículo recibido.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // SECCIÓN 3: INFORMACIÓN DE LA FALLA
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildStepTitle(
                                    '3',
                                    'Información de la falla o síntomas',
                                  ),
                                  const SizedBox(height: 4),

                                  _isLoadingServicios
                                      ? const Center(
                                          child: Padding(
                                            padding: EdgeInsets.all(8.0),
                                            child: CircularProgressIndicator(),
                                          ),
                                        )
                                      : ListView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: _fallasLista.length,
                                          itemBuilder: (context, index) {
                                            final fallaItem =
                                                _fallasLista[index];
                                            final bool esActivaPorVoz =
                                                _fallaActivaIndex == index;

                                            return GestureDetector(
                                              onTap: () => setState(
                                                () => _fallaActivaIndex = index,
                                              ),
                                              child: Container(
                                                margin: const EdgeInsets.only(
                                                  bottom: 12,
                                                ),
                                                padding: const EdgeInsets.all(
                                                  12,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: esActivaPorVoz
                                                        ? accentBlue
                                                        : Colors.grey.shade300,
                                                    width: esActivaPorVoz
                                                        ? 2
                                                        : 1,
                                                  ),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Text(
                                                              'Falla #${index + 1}',
                                                              style: TextStyle(
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color:
                                                                    primaryDark,
                                                              ),
                                                            ),
                                                            if (esActivaPorVoz &&
                                                                _isListening) ...[
                                                              const SizedBox(
                                                                width: 6,
                                                              ),
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          6,
                                                                      vertical:
                                                                          2,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .red
                                                                      .shade50,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        4,
                                                                      ),
                                                                ),
                                                                child: const Text(
                                                                  'Activa (Voz)',
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    color: Colors
                                                                        .red,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ],
                                                        ),
                                                        if (_fallasLista
                                                                .length >
                                                            1)
                                                          InkWell(
                                                            onTap: () =>
                                                                _eliminarFalla(
                                                                  index,
                                                                ),
                                                            child: const Icon(
                                                              Icons
                                                                  .delete_outline,
                                                              color: Colors.red,
                                                              size: 20,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'Descripción *',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color:
                                                                Colors.black87,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        TextFormField(
                                                          controller: fallaItem
                                                              .descripcionController,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 15,
                                                              ),
                                                          decoration: InputDecoration(
                                                            hintText:
                                                                'Describe el síntoma',
                                                            hintStyle:
                                                                TextStyle(
                                                                  color: Colors
                                                                      .grey
                                                                      .shade400,
                                                                  fontSize: 15,
                                                                ),
                                                            prefixIcon: const Icon(
                                                              Icons
                                                                  .build_circle_outlined,
                                                              size: 18,
                                                              color:
                                                                  Colors.grey,
                                                            ),
                                                            filled: true,
                                                            fillColor: bgLight,
                                                            isDense: true,
                                                            contentPadding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      12,
                                                                  vertical: 12,
                                                                ),
                                                            border: OutlineInputBorder(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                              borderSide:
                                                                  BorderSide(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade200,
                                                                  ),
                                                            ),
                                                            enabledBorder: OutlineInputBorder(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                              borderSide:
                                                                  BorderSide(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade200,
                                                                  ),
                                                            ),
                                                          ),
                                                          validator: (value) {
                                                            if (value == null ||
                                                                value
                                                                    .trim()
                                                                    .isEmpty)
                                                              return 'Requerido';
                                                            if (value
                                                                    .trim()
                                                                    .length <
                                                                5)
                                                              return 'Mín 5 caracteres';
                                                            return null;
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 10),
                                                    // CATEGORÍA (Servicio del taller) CON PARSEGURO DE PRECIOS TIPO STRING (RANGO)
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'Categoría (Servicio activo) *',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color:
                                                                Colors.black87,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 48,
                                                          decoration: BoxDecoration(
                                                            color: bgLight,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                            border: Border.all(
                                                              color: Colors
                                                                  .grey
                                                                  .shade200,
                                                            ),
                                                          ),
                                                          padding:
                                                              const EdgeInsets.only(
                                                                left: 8,
                                                                right: 4,
                                                              ),
                                                          child: Row(
                                                            children: [
                                                              const Icon(
                                                                Icons
                                                                    .category_outlined,
                                                                size: 16,
                                                                color:
                                                                    Colors.grey,
                                                              ),
                                                              const SizedBox(
                                                                width: 6,
                                                              ),
                                                              Expanded(
                                                                child: DropdownButtonFormField<String>(
                                                                  value:
                                                                      (_serviciosTaller.any(
                                                                        (s) =>
                                                                            s['nombre'] ==
                                                                            fallaItem.categoria,
                                                                      ))
                                                                      ? fallaItem
                                                                            .categoria
                                                                      : null,
                                                                  hint: const Text(
                                                                    'Selecciona un servicio activo',
                                                                    style: TextStyle(
                                                                      color: Colors
                                                                          .grey,
                                                                      fontSize:
                                                                          15,
                                                                    ),
                                                                  ),
                                                                  icon: const Icon(
                                                                    Icons
                                                                        .keyboard_arrow_down,
                                                                    size: 18,
                                                                    color: Colors
                                                                        .grey,
                                                                  ),
                                                                  decoration: const InputDecoration(
                                                                    border:
                                                                        InputBorder
                                                                            .none,
                                                                    isDense:
                                                                        true,
                                                                    contentPadding:
                                                                        EdgeInsets
                                                                            .zero,
                                                                  ),
                                                                  style: const TextStyle(
                                                                    color: Colors
                                                                        .black,
                                                                    fontSize:
                                                                        15,
                                                                  ),
                                                                  isExpanded:
                                                                      true,
                                                                  items: _serviciosTaller.map((
                                                                    servicio,
                                                                  ) {
                                                                    final nombreServicio =
                                                                        servicio['nombre']
                                                                            ?.toString() ??
                                                                        '';
                                                                    final String
                                                                    precioServicioStr =
                                                                        servicio['precio']
                                                                            ?.toString() ??
                                                                        '0';
                                                                    return DropdownMenuItem<
                                                                      String
                                                                    >(
                                                                      value:
                                                                          nombreServicio,
                                                                      child: Text(
                                                                        '$nombreServicio (\$$precioServicioStr)',
                                                                        style: const TextStyle(
                                                                          fontSize:
                                                                              15,
                                                                        ),
                                                                        overflow:
                                                                            TextOverflow.ellipsis,
                                                                      ),
                                                                    );
                                                                  }).toList(),
                                                                  validator: (value) {
                                                                    if (value ==
                                                                            null ||
                                                                        value
                                                                            .isEmpty)
                                                                      return 'Selecciona un servicio';
                                                                    return null;
                                                                  },
                                                                  onChanged: (val) {
                                                                    setState(() {
                                                                      fallaItem
                                                                              .categoria =
                                                                          val;
                                                                      final servicioSel = _serviciosTaller.firstWhere(
                                                                        (s) =>
                                                                            s['nombre'] ==
                                                                            val,
                                                                        orElse:
                                                                            () =>
                                                                                {},
                                                                      );
                                                                      if (servicioSel
                                                                          .isNotEmpty) {
                                                                        final double
                                                                        precioSrv =
                                                                            _parsePrecioString(
                                                                              servicioSel['precio'],
                                                                            );
                                                                        fallaItem.precioServicio =
                                                                            precioSrv;
                                                                        fallaItem.precioController.text =
                                                                            precioSrv >
                                                                                0
                                                                            ? precioSrv.toStringAsFixed(2)
                                                                            : '';
                                                                      }
                                                                      _calcularCostoTotal();
                                                                    });
                                                                  },
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 10),
                                                    // CAMPO DE PRECIO INDIVIDUAL CON PLACEHOLDER
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'Precio de esta falla/servicio (MXN) *',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color:
                                                                Colors.black87,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        TextFormField(
                                                          controller: fallaItem
                                                              .precioController,
                                                          keyboardType:
                                                              const TextInputType.numberWithOptions(
                                                                decimal: true,
                                                              ),
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 15,
                                                              ),
                                                          decoration: InputDecoration(
                                                            hintText: '0.00',
                                                            hintStyle:
                                                                TextStyle(
                                                                  color: Colors
                                                                      .grey
                                                                      .shade400,
                                                                  fontSize: 15,
                                                                ),
                                                            prefixIcon: const Icon(
                                                              Icons
                                                                  .attach_money,
                                                              size: 18,
                                                              color:
                                                                  Colors.grey,
                                                            ),
                                                            filled: true,
                                                            fillColor: bgLight,
                                                            isDense: true,
                                                            contentPadding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      12,
                                                                  vertical: 12,
                                                                ),
                                                            border: OutlineInputBorder(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                              borderSide:
                                                                  BorderSide(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade200,
                                                                  ),
                                                            ),
                                                            enabledBorder: OutlineInputBorder(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                              borderSide:
                                                                  BorderSide(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade200,
                                                                  ),
                                                            ),
                                                          ),
                                                          onChanged: (val) {
                                                            setState(() {
                                                              fallaItem
                                                                      .precioServicio =
                                                                  double.tryParse(
                                                                    val.trim(),
                                                                  ) ??
                                                                  0.0;
                                                              _calcularCostoTotal();
                                                            });
                                                          },
                                                          validator: (val) {
                                                            if (val == null ||
                                                                val
                                                                    .trim()
                                                                    .isEmpty)
                                                              return 'Requerido';
                                                            if (double.tryParse(
                                                                  val.trim(),
                                                                ) ==
                                                                null)
                                                              return 'Monto inválido';
                                                            return null;
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 10),
                                                    // ASIGNACIÓN DE TRABAJADOR
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'Asignar trabajador',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color:
                                                                Colors.black87,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 48,
                                                          decoration: BoxDecoration(
                                                            color: bgLight,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                            border: Border.all(
                                                              color: Colors
                                                                  .grey
                                                                  .shade200,
                                                            ),
                                                          ),
                                                          padding:
                                                              const EdgeInsets.only(
                                                                left: 8,
                                                                right: 4,
                                                              ),
                                                          child: Row(
                                                            children: [
                                                              const Icon(
                                                                Icons
                                                                    .person_outline,
                                                                size: 16,
                                                                color:
                                                                    Colors.grey,
                                                              ),
                                                              const SizedBox(
                                                                width: 6,
                                                              ),
                                                              Expanded(
                                                                child: DropdownButtonFormField<String>(
                                                                  value:
                                                                      (_equipoTaller.contains(
                                                                        fallaItem
                                                                            .trabajadorAsignado,
                                                                      ))
                                                                      ? fallaItem
                                                                            .trabajadorAsignado
                                                                      : null,
                                                                  hint: const Text(
                                                                    'Selecciona un mecánico',
                                                                    style: TextStyle(
                                                                      color: Colors
                                                                          .grey,
                                                                      fontSize:
                                                                          15,
                                                                    ),
                                                                  ),
                                                                  icon: const Icon(
                                                                    Icons
                                                                        .keyboard_arrow_down,
                                                                    size: 18,
                                                                    color: Colors
                                                                        .grey,
                                                                  ),
                                                                  decoration: const InputDecoration(
                                                                    border:
                                                                        InputBorder
                                                                            .none,
                                                                    isDense:
                                                                        true,
                                                                    contentPadding:
                                                                        EdgeInsets
                                                                            .zero,
                                                                  ),
                                                                  style: const TextStyle(
                                                                    color: Colors
                                                                        .black,
                                                                    fontSize:
                                                                        15,
                                                                  ),
                                                                  isExpanded:
                                                                      true,
                                                                  items: _equipoTaller.map((
                                                                    nombreTrabajador,
                                                                  ) {
                                                                    return DropdownMenuItem<
                                                                      String
                                                                    >(
                                                                      value:
                                                                          nombreTrabajador,
                                                                      child: Text(
                                                                        nombreTrabajador,
                                                                        style: const TextStyle(
                                                                          fontSize:
                                                                              15,
                                                                        ),
                                                                        overflow:
                                                                            TextOverflow.ellipsis,
                                                                      ),
                                                                    );
                                                                  }).toList(),
                                                                  onChanged: (val) {
                                                                    setState(() {
                                                                      fallaItem
                                                                              .trabajadorAsignado =
                                                                          val;
                                                                    });
                                                                  },
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),

                                  // --- BOTÓN "Nueva falla" ---
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: _agregarFalla,
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                        size: 18,
                                        color: Color(0xFF0066FF),
                                      ),
                                      label: const Text(
                                        'Nueva falla',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0066FF),
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ),
                                  _buildDropdownField(
                                    'Prioridad general *',
                                    _selectedPrioridad,
                                    _prioridades,
                                    Icons.error_outline,
                                    (val) => setState(
                                      () => _selectedPrioridad = val,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),
                              // SECCIÓN 4: FECHAS Y ESTADO
                              _buildStepTitle('4', 'Fechas y estado'),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildDateField(
                                      'Ingreso *',
                                      _fechaIngresoController,
                                      () => _seleccionarFecha(
                                        context,
                                        _fechaIngresoController,
                                        true,
                                        esFechaEntrega: false,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildDateField(
                                      'Entrega estimada *',
                                      _fechaEntregaController,
                                      () => _seleccionarFecha(
                                        context,
                                        _fechaEntregaController,
                                        false,
                                        esFechaEntrega: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildDisabledField(
                                'Estado inicial',
                                'Pendiente',
                                Icons.circle_notifications_outlined,
                              ),
                              const SizedBox(height: 24),

                              // SECCIÓN 5: PRESUPUESTO
                              _buildStepTitle('5', 'Presupuesto'),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      'Costo estimado(Automático)',
                                      'Monto',
                                      Icons.attach_money,
                                      controller: _costoEstimadoController,
                                      focusNode: _costoFocus,
                                      suffixText: 'MXN',
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        final parsed = double.tryParse(
                                          value.trim(),
                                        );
                                        if (parsed == null || parsed < 0)
                                          return 'Monto inválido';
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _buildTextField(
                                      'Anticipo *',
                                      'Monto',
                                      Icons.attach_money,
                                      controller: _anticipoController,
                                      focusNode: _anticipoFocus,
                                      suffixText: 'MXN',
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty)
                                          return 'Requerido';
                                        final anticipo = double.tryParse(
                                          value.trim(),
                                        );
                                        final costoEstimado =
                                            double.tryParse(
                                              _costoEstimadoController.text
                                                  .trim(),
                                            ) ??
                                            0.0;

                                        if (anticipo == null || anticipo <= 0)
                                          return 'Mayor a 0';
                                        if (anticipo > costoEstimado)
                                          return 'No mayor al costo';
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildDropdownField(
                                'Método de pago',
                                _selectedMetodoPago,
                                _metodosPago,
                                Icons.credit_card_outlined,
                                (val) =>
                                    setState(() => _selectedMetodoPago = val),
                              ),
                              const SizedBox(height: 24),

                              // SECCIÓN 6: EVIDENCIAS FOTOGRÁFICAS
                              _buildStepTitle('6', 'Evidencias fotográficas'),
                              _buildEvidenciasGrid(),
                              const SizedBox(height: 24),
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
            radius: 11,
            backgroundColor: isIa ? Colors.purple : accentBlue,
            child: Text(
              stepNumber,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isIa) ...[
            const SizedBox(width: 4),
            const Icon(Icons.auto_awesome, color: Colors.purple, size: 15),
          ],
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
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          validator: validator,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
            prefixIcon: Icon(icon, size: 18, color: Colors.grey),
            suffixText: suffixText,
            counterText: "",
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            errorStyle: const TextStyle(fontSize: 12, height: 0.9),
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
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: const EdgeInsets.only(left: 8, right: 4),
          child: Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: (items.contains(currentValue)) ? currentValue : null,
                  hint: const Text(
                    'Elegir',
                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: Colors.grey,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                  isExpanded: true,
                  items: items.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: const TextStyle(fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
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

  Widget _buildDisabledField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.lock_outline, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(
    String label,
    TextEditingController controller,
    VoidCallback onTap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: AbsorbPointer(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Fecha',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 15,
                        ),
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

  Widget _buildEvidenciasGrid() {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _evidenciasUrls.length + 1,
        itemBuilder: (context, index) {
          if (index < _evidenciasUrls.length) {
            final foto = _evidenciasUrls[index];
            return Container(
              width: 90,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                image: DecorationImage(
                  image: NetworkImage(foto),
                  fit: BoxFit.cover,
                ),
              ),
            );
          }
          return GestureDetector(
            onTap: () => _mostrarOpcionesEvidencia(context),
            child: Container(
              width: 90,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF2F7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accentBlue.withValues(alpha: 0.4)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: accentBlue, size: 20),
                  const SizedBox(height: 4),
                  Text(
                    'Agregar',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accentBlue,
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

  Widget _buildBottomActionBar() {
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
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: accentBlue.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _isSaving ? null : () => Navigator.pop(context),
              child: const Text(
                'Cancelar',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              onPressed: _isSaving ? null : _guardarOrden,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Guardar orden',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
