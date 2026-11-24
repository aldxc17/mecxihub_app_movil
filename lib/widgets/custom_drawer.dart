import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/auth/login_view.dart';
import 'package:mecxihub_app_movil/view/perfil/perfil_view.dart';

class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  // --- LÓGICA PARA CERRAR SESIÓN DE FORMA SEGURA ---
  Future<void> _cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs
        .clear(); // Limpia taller_id, is_logged_in y cualquier dato local

    if (context.mounted) {
      Navigator.pop(context); // Cierra el Drawer
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginView()),
        (route) => false, // Elimina todas las pantallas del stack de navegación
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);

    return Drawer(
      child: Container(
        color: const Color(0xFFF4F7FA), // Fondo claro consistente
        child: Column(
          children: [
            // Encabezado del Menú Lateral
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: primaryDark),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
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
              accountName: const Text(
                'MecXiHub',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              accountEmail: null,
            ),
            const Divider(height: 1),

            // Opción: Perfil
            Material(
              child: ListTile(
                leading: const Icon(Icons.person, color: primaryDark),
                tileColor: Colors.transparent,
                title: const Text(
                  'Perfil',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const PerfilView()),
                  );
                },
              ),
            ),
            // const Divider(height: 1),

            // // Opción: Ajustes
            // Material(
            //   child: ListTile(
            //     leading: const Icon(Icons.settings, color: primaryDark),
            //     title: const Text(
            //       'Ajustes',
            //       style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            //     ),
            //     onTap: () {},
            //   ),
            // ),
            // const Divider(height: 1),

            // Opción: Cerrar Sesión
            Material(
              child: ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                tileColor: Colors.transparent,
                title: const Text(
                  'Cerrar sesión',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.redAccent,
                  ),
                ),
                onTap: () => _cerrarSesion(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
