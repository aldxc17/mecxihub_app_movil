import 'package:flutter/material.dart';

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
                              // Logo con degradado llamativo en los colores de MecXiHub
                              Container(
                                height: 85,
                                width: 85,
                                decoration: BoxDecoration(
                                  color: Color.fromRGBO(254, 255, 255, 1),
                                  shape: BoxShape.circle,
                                ),
                                child:
                                Image.asset(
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
                                  color: Colors.white, // Blanco brillante texturizado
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
                        ),
                        
                        const SizedBox(height: 22),

                        // --- INPUT: CONTRASEÑA ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildLabel('Contraseña'),
                            GestureDetector(
                              onTap: () {},
                              child: const Text(
                                '¿La olvidaste?',
                                style: TextStyle(
                                  color: Color(0xFF00E5FF), // Color cian eléctrico ultra visible
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _buildInputField(
                          controller: _passwordController,
                          hint: 'Ingresa tu contraseña',
                          icon: Icons.lock_outline,
                          isObscure: !_isPasswordVisible,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible 
                                  ? Icons.visibility_off_rounded 
                                  : Icons.visibility_rounded,
                              size: 18,
                              color: Colors.white, // Ojo en blanco puro para que se vea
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
                            onPressed: () {
                              if (_formKey.currentState!.validate()) {
                                // Lógica de auth
                              }
                            },
                            child: const Text(
                              'Iniciar Sesión',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),

                        const Spacer(flex: 3),

                        // --- PIE DE PÁGINA (REGISTRO) ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              '¿Aún no tienes cuenta? ',
                              style: TextStyle(
                                color: Colors.white, // Blanco de alto contraste
                                fontSize: 12,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {},
                              child: const Text(
                                'Regístrate aquí',
                                style: TextStyle(
                                  color: Color(0xFF00E5FF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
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

  // --- COMPONENTES VISUALES CORREGIDOS CON ALTO CONTRASTE ---

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.white, // Cambiado a Blanco Puro para visibilidad total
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
  }) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12), // Más sólido el fondo del input
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25), // Borde más marcado para dar estructura
          width: 1.2,
        ),
      ),
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white), // Icono izquierdo en blanco puro
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: controller,
              obscureText: isObscure,
              keyboardType: keyboardType,
              style: const TextStyle(
                color: Colors.white, // El texto que escribe el usuario ahora resalta al 100%
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45), // Hint mucho más visible
                  fontSize: 12,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (suffixIcon != null) suffixIcon,
        ],
      ),
    );
  }
}