import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart'; // Ajusta la ruta si es necesario

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  // Constantes de diseño corporativo de MecXiHub
  final Color primaryDark = const Color(0xFF002244);
  final Color bgLight = const Color(0xFFF4F7FA);
  final Color accentBlue = const Color(0xFF0066FF);

  // Controladores e indicadores de estado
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

  // --- MÉTODO: LÓGICA DE INICIO DE SESIÓN CON FIRESTORE Y PREFERENCES ---
  Future<void> _iniciarSesion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final String inputEmail = _emailController.text.trim();
    final String inputPassword = _passwordController.text.trim();

    try {
      // 1. Buscar coincidencia en la colección 'usuarios'
      final QuerySnapshot userQuery = await FirebaseFirestore.instance
          .collection('usuarios')
          .where('email', isEqualTo: inputEmail)
          .where('password', isEqualTo: inputPassword)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        if (mounted) {
          _mostrarSnackBar('Correo o contraseña incorrectos.', Colors.red);
        }
        return;
      }

      final userData = userQuery.docs.first.data() as Map<String, dynamic>;

      if (userData['activo'] == false) {
        if (mounted) {
          _mostrarSnackBar('Esta cuenta está desactivada.', Colors.orange);
        }
        return;
      }

      final String? tallerId = userData['taller_id'];

      if (tallerId == null || tallerId.isEmpty) {
        if (mounted) {
          _mostrarSnackBar('El usuario no tiene un taller asignado.', Colors.orange);
        }
        return;
      }

      // 2. Guardar la sesión activa localmente en el dispositivo
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('taller_id', tallerId);
      await prefs.setBool('is_logged_in', true);

      // 3. Redirigir al DashboardView pasando el tallerId
      if (mounted) {
        _mostrarSnackBar('¡Bienvenido ${userData['nombre_completo'] ?? ''}!', Colors.green);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardView(tallerId: tallerId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _mostrarSnackBar('Error de conexión: $e', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _mostrarSnackBar(String mensaje, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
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

                        // --- LOGO Y TITULO DE MECXIHUB ---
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
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  height: 35,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.build_circle,
                                    color: Colors.orange,
                                    size: 28,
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
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Gestión inteligente para tu taller mecánico',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),

                        const Spacer(flex: 2),

                        // --- INPUT: CORREO ELECTRÓNICO ---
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

                        // --- INPUT: CONTRASEÑA ---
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

                        const SizedBox(height: 36),

                        // --- BOTÓN DE ENTRAR ---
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
                                      fontSize: 13,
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
        fontSize: 14,
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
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
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 12,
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