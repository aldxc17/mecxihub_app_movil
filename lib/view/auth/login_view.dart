import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final Color primaryDark = const Color(0xFF002244);
  final Color bgLight = const Color(0xFFF4F7FA);
  final Color accentBlue = const Color(0xFF0066FF);

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // --- VARIABLES DE CONTROL PARA INTENTOS FALLIDOS Y BLOQUEO ---
  int _intentosFallidos = 0;
  bool _isBloqueado = false;
  int _tiempoRestanteBloqueo = 0;
  Timer? _timerBloqueo;
  int _segundosBloqueoActual = 30;

  // --- RECONOCEDORES DE GESTOS PARA ENLACES LEGALES ---
  late final TapGestureRecognizer _privacidadRecognizer;
  late final TapGestureRecognizer _terminosRecognizer;

  @override
  void initState() {
    super.initState();
    _privacidadRecognizer = TapGestureRecognizer()
      ..onTap = () {
        if (!_isBloqueado) _mostrarModalAvisoPrivacidad();
      };
    _terminosRecognizer = TapGestureRecognizer()
      ..onTap = () {
        if (!_isBloqueado) _mostrarModalTerminosYCondiciones();
      };
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _timerBloqueo?.cancel();
    _privacidadRecognizer.dispose();
    _terminosRecognizer.dispose();
    super.dispose();
  }

  // --- INICIAR TEMPORIZADOR DE BLOQUEO ---
  void _iniciarBloqueo() {
    setState(() {
      _isBloqueado = true;
      _tiempoRestanteBloqueo = _segundosBloqueoActual;
    });

    _timerBloqueo?.cancel();
    _timerBloqueo = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_tiempoRestanteBloqueo > 1) {
        setState(() {
          _tiempoRestanteBloqueo--;
        });
      } else {
        timer.cancel();
        setState(() {
          _isBloqueado = false;
          _intentosFallidos = 0;
          if (_segundosBloqueoActual < 60) {
            _segundosBloqueoActual += 30;
          }
        });
      }
    });
  }

  // --- ABRIR ENLACE EXTERNO ---
  Future<void> _abrirEnlaceExterno(String rawUrl) async {
    if (_isBloqueado) return;

    final Uri url = Uri.parse(rawUrl);
    try {
      await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint("No se pudo abrir la URL: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo abrir el enlace: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

// --- MODAL: AVISO DE PRIVACIDAD Y PERMISOS ---
  void _mostrarModalAvisoPrivacidad() {
    _mostrarModalLegal(
      titulo: 'Aviso de Privacidad',
      subtitulo: 'Confidencialidad de la información y permisos de la aplicación',
      secciones: [
        const _SeccionLegal(
          encabezado: '1. Alcance y responsable de la información',
          cuerpo:
              'MecXiHub (aplicación móvil) está dirigida exclusivamente a administradores de talleres mecánicos debidamente registrados. Recabamos datos de autenticación (correo electrónico), perfil del administrador y registros operativos del taller (órdenes de trabajo, vehículos y evidencias) con la única finalidad de gestionar las operaciones internas del taller y mantener la seguridad de la cuenta.',
        ),
        const _SeccionLegal(
          encabezado: '2. Confidencialidad y resguardo de datos',
          cuerpo:
              'La información operativa y de acceso se almacena en infraestructura en la nube con controles de autenticación y aislamiento por taller. MecXiHub no comercializa ni cede datos personales a terceros ajenos a la operación del servicio. El administrador puede solicitar la actualización o baja de su cuenta a través de los canales oficiales de soporte.',
        ),
        const _SeccionLegal(
          encabezado: '3. Uso del asistente de Inteligencia Artificial (IA)',
          cuerpo:
              'La aplicación integra un asistente tipo chatbot configurado mediante reglas del sistema para responder únicamente consultas relacionadas con mecánica automotriz y gestión de taller (bloqueando temas ajenos como recetas, entretenimiento u otros). Las consultas ingresadas son procesadas por los servidores del proveedor de inteligencia artificial externo para generar la respuesta, sujeto a sus propias políticas de tratamiento y retención de datos.',
        ),
        const _SeccionLegal(
          encabezado: '4. Lista de permisos especiales en el dispositivo',
          cuerpo:
              '• Cámara: Se utiliza únicamente cuando el administrador captura fotografías de vehículos, fallas o evidencias para órdenes de trabajo. La aplicación siempre solicita autorización explícita del usuario antes de acceder a la cámara.\n'
              '• Notificaciones Push: Se utilizan para enviar alertas, avisos operativos y actualizaciones relevantes sobre la actividad del taller.\n'
              '• Micrófono: Se utiliza exclusivamente para la función de dictado por voz dentro de la aplicación, previa autorización del usuario.\n'
              '• GPS / Ubicación, Contactos, SMS, Llamadas y Almacenamiento externo masivo: La aplicación no solicita ni utiliza ninguno de estos permisos.',
        ),
      ],
    );
  }

  // --- MODAL: TÉRMINOS Y CONDICIONES ---
  void _mostrarModalTerminosYCondiciones() {
    _mostrarModalLegal(
      titulo: 'Términos y Condiciones',
      subtitulo: 'Contrato de uso del software y tipo de licencia',
      secciones: [
        const _SeccionLegal(
          encabezado: '1. Tipo de licencia de uso del software',
          cuerpo:
              'MecXiHub otorga una licencia de uso propietaria, limitada, no exclusiva, intransferible y revocable para utilizar la aplicación móvil conforme a estos términos. Queda prohibida la reproducción, ingeniería inversa, redistribución o comercialización no autorizada del software, su código fuente, interfaces y elementos visuales.',
        ),
        const _SeccionLegal(
          encabezado: '2. Perfil de usuario autorizado (Solo Administradores)',
          cuerpo:
              'El acceso y uso de la aplicación móvil MecXiHub está restringido exclusivamente a cuentas con rol de Administrador de Taller asignado. Los usuarios conductores o clientes finales no tienen acceso a esta aplicación móvil.',
        ),
        const _SeccionLegal(
          encabezado: '3. Uso correcto del asistente de IA y del sistema',
          cuerpo:
              'El administrador se compromete a resguardar sus credenciales de acceso, registrar información verídica en sus órdenes de trabajo y utilizar el asistente de inteligencia artificial únicamente como apoyo técnico en temas de mecánica y operación del taller. Las respuestas generadas por la IA son orientativas y no sustituyen el criterio técnico profesional del mecánico.',
        ),
        const _SeccionLegal(
          encabezado: '4. Disponibilidad del servicio y responsabilidades',
          cuerpo:
              'El funcionamiento de la aplicación depende de la conexión a internet y de servicios en la nube de terceros (autenticación, base de datos, notificaciones push y motor de IA). MecXiHub podrá realizar actualizaciones o mantenimientos para mejorar el rendimiento y la seguridad de la plataforma.',
        ),
      ],
    );
  }

  // --- PLANTILLA REUTILIZABLE PARA MODALES LEGALES ---
  void _mostrarModalLegal({
    required String titulo,
    required String subtitulo,
    required List<_SeccionLegal> secciones,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: primaryDark,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                titulo,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitulo,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      itemCount: secciones.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final seccion = secciones[index];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                seccion.encabezado,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                seccion.cuerpo,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Entendido',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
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

  // --- LÓGICA DE INICIO DE SESIÓN CON FIREBASE AUTHENTICATION ---
  Future<void> _iniciarSesion() async {
    if (_isBloqueado) return;

    // Validar si los campos están vacíos o tienen formato incorrecto
    if (!_formKey.currentState!.validate()) {
      final emailVal = _emailController.text.trim();
      final passVal = _passwordController.text.trim();

      if (emailVal.isEmpty && passVal.isEmpty) {
        _mostrarSnackBar('Usuario y contraseña requeridos.', Colors.orange);
      } else {
        _mostrarSnackBar(
          'Por favor, corrige los errores en el formulario.',
          Colors.orange,
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    final String inputEmail = _emailController.text.trim();
    final String inputPassword = _passwordController.text.trim();

    try {
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: inputEmail,
            password: inputPassword,
          );

      final User? user = userCredential.user;

      if (user == null) {
        setState(() => _intentosFallidos++);
        if (_intentosFallidos >= 3) {
          _iniciarBloqueo();
          if (mounted) {
            _mostrarSnackBar(
              'Demasiados intentos fallidos. Cuenta bloqueada temporalmente.',
              Colors.red,
            );
          }
        } else {
          if (mounted) {
            _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
          }
        }
        return;
      }

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      Map<String, dynamic>? userData;

      if (userDoc.exists) {
        userData = userDoc.data() as Map<String, dynamic>?;
      } else {
        final QuerySnapshot userQuery = await FirebaseFirestore.instance
            .collection('usuarios')
            .where('email', isEqualTo: inputEmail)
            .limit(1)
            .get();

        if (userQuery.docs.isNotEmpty) {
          userData = userQuery.docs.first.data() as Map<String, dynamic>?;
        }
      }

      if (userData == null) {
        setState(() => _intentosFallidos++);
        if (_intentosFallidos >= 3) {
          _iniciarBloqueo();
          if (mounted) {
            _mostrarSnackBar(
              'Demasiados intentos fallidos. Cuenta bloqueada temporalmente.',
              Colors.red,
            );
          }
        } else {
          if (mounted) {
            _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
          }
        }
        return;
      }

      if (userData['activo'] == false) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          _mostrarSnackBar('Esta cuenta está desactivada.', Colors.orange);
        }
        return;
      }

      final String? tallerId = userData['taller_id'];

      if (tallerId == null || tallerId.isEmpty) {
        if (mounted) {
          _mostrarSnackBar(
            'El usuario no tiene un taller asignado.',
            Colors.orange,
          );
        }
        return;
      }

      _intentosFallidos = 0;
      _segundosBloqueoActual = 30;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('taller_id', tallerId);
      await prefs.setBool('is_logged_in', true);

      if (mounted) {
        _mostrarSnackBar(
          '¡Bienvenido ${userData['nombre_completo'] ?? ''}!',
          Colors.green,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardView(tallerId: tallerId),
          ),
        );
      }
    } on FirebaseAuthException catch (_) {
      setState(() => _intentosFallidos++);

      const String mensaje = 'Usuario o contraseña incorrectos.';

      if (_intentosFallidos >= 3) {
        _iniciarBloqueo();
        if (mounted) {
          _mostrarSnackBar(
            'Demasiados intentos fallidos. Bloqueado por $_segundosBloqueoActual segundos.',
            Colors.red,
          );
        }
      } else {
        if (mounted) _mostrarSnackBar(mensaje, Colors.red);
      }
    } catch (_) {
      setState(() => _intentosFallidos++);
      if (_intentosFallidos >= 3) {
        _iniciarBloqueo();
      }
      if (mounted) {
        _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarSnackBar(String mensaje, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const TextStyle linkStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
      fontSize: 14,
      decoration: TextDecoration.underline,
    );

    return Scaffold(
      backgroundColor: primaryDark,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(flex: 2),

                        // --- LOGO Y TÍTULO ---
                        Center(
                          child: Column(
                            children: [
                              Container(
                                height: 85,
                                width: 85,
                                decoration: const BoxDecoration(
                                  color: Color.fromRGBO(254, 255, 255, 1),
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(6.0),
                                  child: Image.asset(
                                    "assets/images/logo.png",
                                    height: 35,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                              Icons.build_circle,
                                              size: 28,
                                            ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'MecXiHub',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Gestión inteligente para tu taller mecánico',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        const Spacer(flex: 2),

                        // --- BANNER DE ADVERTENCIA DE BLOQUEO ---
                        if (_isBloqueado) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: Colors.red.shade900.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.redAccent),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.lock_clock,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Bloqueado. Espera $_tiempoRestanteBloqueo s',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // --- CORREO ELECTRÓNICO ---
                        _buildLabel('Correo electrónico'),
                        const SizedBox(height: 6),
                        // 🛑 Propiedad enabled basada en _isBloqueado (permite abrir teclado pero no escribir)
                        Opacity(
                          opacity: _isBloqueado ? 0.5 : 1.0,
                          child: _buildInputField(
                            controller: _emailController,
                            hint: 'ejemplo@mecxihub.com',
                            icon: Icons.email_outlined,
                            enabled: !_isBloqueado,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Usuario y contraseña requeridos.';
                              }
                              final emailRegex = RegExp(
                                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                              );
                              if (!emailRegex.hasMatch(value.trim())) {
                                return 'Ingresa un correo válido.';
                              }
                              return null;
                            },
                          ),
                        ),

                        const SizedBox(height: 18),

                        // --- CONTRASEÑA ---
                        _buildLabel('Contraseña'),
                        const SizedBox(height: 6),
                        Opacity(
                          opacity: _isBloqueado ? 0.5 : 1.0,
                          child: _buildInputField(
                            controller: _passwordController,
                            hint: 'Ingresa tu contraseña',
                            icon: Icons.lock_outline,
                            enabled: !_isBloqueado,
                            isObscure: !_isPasswordVisible,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Usuario y contraseña requeridos.';
                              }
                              return null;
                            },
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                              onPressed: _isBloqueado
                                  ? null
                                  : () {
                                      setState(
                                        () => _isPasswordVisible =
                                            !_isPasswordVisible,
                                      );
                                    },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: _isBloqueado
                                  ? null
                                  : () => _abrirEnlaceExterno(
                                      'https://mecxihub.com/login?modal=recuperar',
                                    ),
                              child: const Text(
                                '¿Olvidaste tu contraseña? ',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),

                        // --- BOTÓN INICIAR SESIÓN ---
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: accentBlue.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isBloqueado
                                  ? Colors.grey
                                  : accentBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            onPressed: (_isLoading || _isBloqueado)
                                ? null
                                : _iniciarSesion,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _isBloqueado
                                        ? 'Bloqueado (${_tiempoRestanteBloqueo}s)'
                                        : 'Iniciar Sesión',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),

                        const Spacer(flex: 3),
                        const SizedBox(height: 16),

                        // --- OPCIONES LEGALES CON MODALES INDEPENDIENTES ---
                        Center(
                          child: Opacity(
                            opacity: _isBloqueado ? 0.5 : 1.0,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Aviso de Privacidad',
                                    style: linkStyle,
                                    recognizer: _privacidadRecognizer,
                                  ),
                                  const TextSpan(
                                    text: '  ·  ',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Términos y Condiciones',
                                    style: linkStyle,
                                    recognizer: _terminosRecognizer,
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- COMPONENTES VISUALES ---

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isObscure = false,
    bool enabled = true,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isObscure,
      keyboardType: keyboardType,
      validator: validator,
      enabled:
          enabled, // 🛑 Bloquea la escritura en el input pero permite abrir y cerrar el teclado
      style: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: Colors.white,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 13,
        ),
        prefixIcon: Icon(icon, size: 16, color: Colors.white),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.12),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1.2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF0066FF), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: const TextStyle(
          color: Colors.redAccent,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SeccionLegal {
  final String encabezado;
  final String cuerpo;

  const _SeccionLegal({
    required this.encabezado,
    required this.cuerpo,
  });
}