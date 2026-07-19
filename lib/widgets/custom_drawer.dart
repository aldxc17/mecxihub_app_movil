import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/auth/login_view.dart';
import 'package:mecxihub_app_movil/view/perfil/perfil_view.dart';
//import 'package:mecxihub_app_movil/view/vehiculos/vehiculos_view.dart';

class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);

    return Drawer(
      child: Container(
        color: const Color(
          0xFFF4F7FA,
        ), // Color de fondo claro consistente con la app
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
                'MecXiHub Taller',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              accountEmail: null,
            ),

            // Opción: Vehículos
            // Material(
            //   child: ListTile(
            //     leading: const Icon(Icons.directions_car, color: primaryDark),
            //     tileColor: Colors.transparent,
            //     title: const Text(
            //       'Vehículos',
            //       style: TextStyle(fontWeight: FontWeight.w600),
            //     ),
            //     onTap: () {
            //       Navigator.pop(
            //         context,
            //       ); // Cierra el menú lateral antes de navegar
            //       Navigator.pushReplacement(
            //         context,
            //         MaterialPageRoute(
            //           builder: (context) => const VehiculosView(),
            //         ),
            //       );
            //     },
            //   ),
            // ),
            const Divider(height: 1),

            // Opción: Perfil
            Material(
              child: ListTile(
                leading: const Icon(Icons.person, color: primaryDark),
                tileColor: Colors.transparent,
                title: const Text(
                  'Perfil',
                  style: TextStyle(fontWeight: FontWeight.w600),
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
            const Divider(height: 1),
            // Opción: Ajustes
            Material(
              child: ListTile(
                leading: const Icon(Icons.settings, color: primaryDark),
                title: const Text(
                  'Ajustes',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {},
              ),
            ),
            const Divider(height: 1),
            Material(
              child: ListTile(
                leading: const Icon(Icons.login, color: primaryDark),
                tileColor: Colors.transparent,
                title: Text(
                  'Iniciar sesión',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginView()
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
