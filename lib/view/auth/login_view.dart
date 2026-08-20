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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- LÓGICA DE INICIO DE SESIÓN CON FIREBASE AUTHENTICATION ---
  Future<void> _iniciarSesion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final String inputEmail = _emailController.text.trim();
    final String inputPassword = _passwordController.text.trim();

    try {
      // 1. Autenticar credenciales contra Firebase Auth
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: inputEmail,
        password: inputPassword,
      );

      final User? user = userCredential.user;

      if (user == null) {
        if (mounted) _mostrarSnackBar('Error al autenticar el usuario.', Colors.red);
        return;
      }

      // 2. Buscar información del perfil en Firestore
      // Se intenta buscar primero por el ID del documento igual al UID del usuario autenticado
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      Map<String, dynamic>? userData;

      if (userDoc.exists) {
        userData = userDoc.data() as Map<String, dynamic>?;
      } else {
        // Si el documento en Firestore tiene un ID manual (ej. 'usuarios_01'), buscamos por correo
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
        if (mounted) _mostrarSnackBar('No se encontraron datos de perfil para este usuario.', Colors.red);
        return;
      }

      // 3. Validar si la cuenta está activa
      if (userData['activo'] == false) {
        await FirebaseAuth.instance.signOut(); // Cerramos la sesión de auth
        if (mounted) _mostrarSnackBar('Esta cuenta está desactivada.', Colors.orange);
        return;
      }

      final String? tallerId = userData['taller_id'];

      if (tallerId == null || tallerId.isEmpty) {
        if (mounted) _mostrarSnackBar('El usuario no tiene un taller asignado.', Colors.orange);
        return;
      }

      // 4. Guardar sesión activa localmente
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('taller_id', tallerId);
      await prefs.setBool('is_logged_in', true);

      // 5. Redirigir al DashboardView
      if (mounted) {
        _mostrarSnackBar('¡Bienvenido ${userData['nombre_completo'] ?? ''}!', Colors.green);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardView(tallerId: tallerId),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String mensaje = 'Error al iniciar sesión.';

      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        mensaje = 'Correo o contraseña incorrectos.';
      } else if (e.code == 'invalid-email') {
        mensaje = 'El formato de correo no es válido.';
      } else if (e.code == 'user-disabled') {
        mensaje = 'Esta cuenta ha sido deshabilitada.';
      }

      if (mounted) _mostrarSnackBar(mensaje, Colors.red);
    } catch (e) {
      if (mounted) _mostrarSnackBar('Error de conexión: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarSnackBar(String mensaje, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje, style: const TextStyle(fontSize: 13)),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryDark,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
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
                                    errorBuilder: (context, error, stackTrace) =>
                                        const Icon(Icons.build_circle, size: 28),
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
                                  fontSize: 13, // Subido de 12 a 13 sp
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

                        // --- CORREO ELECTRÓNICO ---
                        _buildLabel('Correo electrónico'),
                        const SizedBox(height: 6),
                        _buildInputField(
                          controller: _emailController,
                          hint: 'ejemplo@mecxihub.com',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Ingresa tu correo';
                            }
                            if (!value.contains('@')) {
                              return 'Ingresa un correo válido';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 22),

                        // --- CONTRASEÑA ---
                        _buildLabel('Contraseña'),
                        const SizedBox(height: 6),
                        _buildInputField(
                          controller: _passwordController,
                          hint: 'Ingresa tu contraseña',
                          icon: Icons.lock_outline,
                          isObscure: !_isPasswordVisible,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Ingresa tu contraseña';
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
                            onPressed: () {
                              setState(() => _isPasswordVisible = !_isPasswordVisible);
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              '¿Olvidaste tu contraseña? ',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            GestureDetector(
                              onTap: () async {
                                final Uri url = Uri.parse('https://pub.dev/documentation/url_launcher/latest/');
                                
                                try {
                                  // Forzamos la apertura externa sin depender del canLaunchUrl
                                  await launchUrl(
                                    url, 
                                    mode: LaunchMode.externalApplication,
                                  );
                                } catch (e) {
                                  debugPrint("No se pudo abrir la URL: $e");
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('No se pudo abrir el enlace: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              child: const Text(
                                'Haz clic aquí',
                                style: TextStyle(
                                  color: Colors.blue,
                                  decoration: TextDecoration.underline,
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
                              )
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            onPressed: _isLoading ? null : _iniciarSesion,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Iniciar Sesión',
                                    style: TextStyle(
                                      fontSize: 14, // Subido a 14 sp para legibilidad de botones
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),

                        const Spacer(flex: 4),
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
        fontSize: 13, // Estandarizado a 13 sp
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
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: controller,
              obscureText: isObscure,
              keyboardType: keyboardType,
              validator: validator,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13, // Subido a 13 sp para una escritura clara
                fontWeight: FontWeight.w500,
              ),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                errorStyle: const TextStyle(height: 0, fontSize: 0),
              ),
            ),
          ),
          if (suffixIcon != null) suffixIcon,
        ],
      ),
    );
  }
}