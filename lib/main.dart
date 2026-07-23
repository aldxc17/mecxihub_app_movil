import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/auth/login_view.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart'; // Ajusta la ruta si cambia en tu proyecto
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Método que revisa si el usuario ya tiene sesión iniciada
  Future<Widget> _obtenerPantallaInicial() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;
    final String? tallerId = prefs.getString('taller_id');

    if (isLoggedIn && tallerId != null && tallerId.isNotEmpty) {
      return DashboardView(tallerId: tallerId);
    } else {
      return const LoginView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
      ),
      home: FutureBuilder<Widget>(
        future: _obtenerPantallaInicial(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF002244),
              body: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }
          return snapshot.data ?? const LoginView();
        },
      ),
    );
  }
}