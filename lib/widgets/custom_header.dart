import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/view/notificaciones/notificaciones_view.dart';

class CustomHeader extends StatelessWidget {
  const CustomHeader({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22.0, horizontal: 16.0),

      decoration: BoxDecoration(color: primaryDark),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,

        children: [
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),

            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,

              mainAxisSize: MainAxisSize.min,

              children: [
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

                const SizedBox(height: 4),

                const Text(
                  'MecXiHub',

                  style: TextStyle(
                    color: Colors.white,

                    fontSize: 14,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,

                  color: Colors.white,
                ),

                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificacionesView())
                    );
                },
              ),

              Positioned(
                right: 8,

                top: 8,

                child: Container(
                  padding: const EdgeInsets.all(4),

                  decoration: const BoxDecoration(
                    color: Colors.red,

                    shape: BoxShape.circle,
                  ),

                  child: const Text(
                    '3',

                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
