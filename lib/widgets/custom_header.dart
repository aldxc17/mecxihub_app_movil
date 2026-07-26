import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/notificaciones/notificaciones_view.dart';

class CustomHeader extends StatelessWidget {
  const CustomHeader({super.key});

  // Obtener el ID del taller desde SharedPreferences de forma segura
  Future<String> _getTallerIdEfectivo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString('taller_id');
      if (savedId != null && savedId.isNotEmpty) {
        return savedId;
      }
    } catch (_) {}
    return 'taller_01';
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF002244);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      decoration: const BoxDecoration(color: primaryDark),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // BOTÓN MENÚ LATERAL (DRAWER) CON BUILDER SEGURO
          Builder(
            builder: (btnContext) {
              return IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () {
                  Scaffold.of(btnContext).openDrawer();
                },
              );
            },
          ),

          // LOGO Y TÍTULO CENTRADOS
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 32,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.build_circle,
                    color: Colors.orange,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'MecXiHub',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // ÍCONO DE CAMPANA CON CONTADOR EN TIEMPO REAL
          FutureBuilder<String>(
            future: _getTallerIdEfectivo(),
            builder: (context, idSnapshot) {
              final currentTallerId = idSnapshot.data ?? 'taller_01';

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('notificaciones')
                    .where('taller_id', isEqualTo: currentTallerId)
                    .where('leido', isEqualTo: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  final int sinLeerCount = snapshot.data?.docs.length ?? 0;

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => NotificacionesView(tallerId: currentTallerId),
                            ),
                          );
                        },
                      ),

                      // BURBUJA ROJA DE CONTADOR
                      if (sinLeerCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              sinLeerCount > 9 ? '9+' : '$sinLeerCount',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}