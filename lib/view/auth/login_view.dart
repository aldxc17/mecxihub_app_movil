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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _timerBloqueo?.cancel();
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
          if (mounted)
            _mostrarSnackBar(
              'Demasiados intentos fallidos. Cuenta bloqueada temporalmente.',
              Colors.red,
            );
        } else {
          if (mounted)
            _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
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
          if (mounted)
            _mostrarSnackBar(
              'Demasiados intentos fallidos. Cuenta bloqueada temporalmente.',
              Colors.red,
            );
        } else {
          if (mounted)
            _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
        }
        return;
      }

      if (userData['activo'] == false) {
        await FirebaseAuth.instance.signOut();
        if (mounted)
          _mostrarSnackBar('Esta cuenta está desactivada.', Colors.orange);
        return;
      }

      final String? tallerId = userData['taller_id'];

      if (tallerId == null || tallerId.isEmpty) {
        if (mounted)
          _mostrarSnackBar(
            'El usuario no tiene un taller asignado.',
            Colors.orange,
          );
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
        if (mounted)
          _mostrarSnackBar(
            'Demasiados intentos fallidos. Bloqueado por $_segundosBloqueoActual segundos.',
            Colors.red,
          );
      } else {
        if (mounted) _mostrarSnackBar(mensaje, Colors.red);
      }
    } catch (_) {
      setState(() => _intentosFallidos++);
      if (_intentosFallidos >= 3) {
        _iniciarBloqueo();
      }
      if (mounted)
        _mostrarSnackBar('Usuario o contraseña incorrectos.', Colors.red);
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
      fontSize: 15,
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
                                  : () => _abrirEnlaceExterno('https://mecxihub.com/login?modal=recuperar'),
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

                        const Spacer(flex: 4),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Aviso de Privacidad',
                                      style: linkStyle,
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => _abrirEnlaceExterno('https://mecxihub.com/privacidad'),
                                    ),
                                    const TextSpan(
                                      text: ' · ',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Términos y Condiciones',
                                      style: linkStyle,
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => _abrirEnlaceExterno('https://mecxihub.com/terminos'),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),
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
