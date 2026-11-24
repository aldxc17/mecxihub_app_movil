import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:mecxihub_app_movil/services/connectivity_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mecxihub_app_movil/view/auth/login_view.dart';
import 'package:mecxihub_app_movil/view/dashboard/dashboard_view.dart';
import 'package:mecxihub_app_movil/services/notification_service.dart';
import 'firebase_ai_options.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inicializar Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
    if (kDebugMode) {
      await _requestDebugAppCheckToken(FirebaseAppCheck.instance);
    }
    await _verifyAppCheckToken(
      FirebaseAppCheck.instance,
      forceRefresh: kReleaseMode,
    );
  } on Exception catch (error) {
    debugPrint(
      '[AppCheck] No se pudo activar App Check para '
      '${FirebaseAppCheck.instance.app.name}: $error',
    );
  }

  if (defaultTargetPlatform == TargetPlatform.android) {
    final aiApp =
        Firebase.apps.any((app) => app.name == FirebaseAiOptions.appName)
        ? Firebase.app(FirebaseAiOptions.appName)
        : await Firebase.initializeApp(
            name: FirebaseAiOptions.appName,
            options: FirebaseAiOptions.android,
          );

    final aiAppCheck = FirebaseAppCheck.instanceFor(app: aiApp);
    try {
      await aiAppCheck.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
      if (kDebugMode) {
        await _requestDebugAppCheckToken(aiAppCheck);
      }
      await _verifyAppCheckToken(aiAppCheck, forceRefresh: kReleaseMode);
    } on Exception catch (error) {
      debugPrint(
        '[AppCheck] No se pudo activar App Check para '
        '${aiApp.name}: $error',
      );
    }
  }

  // 2. Obtener el taller_id guardado previamente para suscribir las notificaciones push
  final prefs = await SharedPreferences.getInstance();
  final String savedTallerId = prefs.getString('taller_id') ?? 'taller_01';

  // 3. Inicializar el servicio de Notificaciones (Push y Locales)
  await NotificationService.initialize(defaultTallerId: savedTallerId);
  ConnectivityService().initialize();
  runApp(const MyApp());
}

Future<void> _requestDebugAppCheckToken(FirebaseAppCheck appCheck) async {
  final app = appCheck.app;
  debugPrint(
    '[AppCheck] Solicitando token debug para app=${app.name} '
    'proyecto=${app.options.projectId} appId=${app.options.appId}. '
    'Registra el token debug emitido por Firebase en ese proyecto.',
  );
  try {
    final token = await appCheck.getToken(true);
    if (token == null) {
      debugPrint(
        '[AppCheck] No se devolvió token para ${app.name}. '
        'Revisa Logcat y la configuración del proveedor debug.',
      );
    } else {
      debugPrint(
        '[AppCheck] Se obtuvo token para ${app.name}. '
        'Busca el token emitido por "DebugAppCheckProvider" en Logcat y '
        'regístralo como token debug de esta app en el proyecto indicado. '
        'El valor del token no se imprime desde la aplicación.',
      );
    }
  } on Exception catch (error) {
    debugPrint(
      '[AppCheck] No se pudo solicitar token debug para ${app.name} '
      '(${app.options.projectId}): $error',
    );
  }
}

Future<void> _verifyAppCheckToken(
  FirebaseAppCheck appCheck, {
  required bool forceRefresh,
}) async {
  try {
    final token = await appCheck.getToken(forceRefresh);
    debugPrint(
      '[AppCheck] Token disponible app=${appCheck.app.name} '
      'proyecto=${appCheck.app.options.projectId} '
      'appId=${appCheck.app.options.appId} '
      'obtenido=${token != null}.',
    );
  } on Exception catch (error) {
    debugPrint(
      '[AppCheck] No se pudo obtener token app=${appCheck.app.name} '
      'proyecto=${appCheck.app.options.projectId}: $error',
    );
  }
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
      navigatorKey: ConnectivityService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: false),
      home: FutureBuilder<Widget>(
        future: _obtenerPantallaInicial(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              backgroundColor: const Color(0xFF002244),
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // --- LOGO RECORTADO EN CÍRCULO PERFECTO ---
                    ClipOval(
                      child: Container(
                        width: 90,
                        height: 90,
                        color: Colors.white,
                        padding: const EdgeInsets.all(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.build_circle,
                                color: Colors.orange,
                                size: 45,
                              ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  ],
                ),
              ),
            );
          }
          return snapshot.data ?? const LoginView();
        },
      ),
    );
  }
}
