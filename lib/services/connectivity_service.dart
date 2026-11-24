import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _subscription;

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  bool _wasOffline = false;

  void initialize() {
    // 1. Verificamos el estado real apenas arranca la app
    _verificarEstadoInicial();

    // 2. Escuchamos los cambios en tiempo real
    _subscription = _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) async {
      await _procesarCambioConexion(results);
    });
  }

  Future<void> _verificarEstadoInicial() async {
    final results = await _connectivity.checkConnectivity();
    final bool hasInterface =
        !results.contains(ConnectivityResult.none) && results.isNotEmpty;

    bool hasInternet = false;
    if (hasInterface) {
      hasInternet = await _verificarInternetReal();
    }

    // Si de entrada no hay internet real, marcamos que estábamos offline para que al primer evento dispare o sepa el estado
    _wasOffline = !hasInterface || !hasInternet;
  }

  Future<void> _procesarCambioConexion(List<ConnectivityResult> results) async {
    final bool hasInterface =
        !results.contains(ConnectivityResult.none) && results.isNotEmpty;

    bool hasInternet = false;
    if (hasInterface) {
      // Aunque el switch de datos o wifi esté encendido, aquí probamos si hay salida real a internet
      hasInternet = await _verificarInternetReal();
    }

    // Es offline si no hay interfaz O si teniendo interfaz no hay salida real a internet (sin datos/sin saldo)
    final bool isOffline = !hasInterface || !hasInternet;

    if (isOffline && !_wasOffline) {
      _wasOffline = true;
      _mostrarAlertaConexion(
        '¡Sin conexión a internet!',
        'Verifica tus datos móviles o tu red Wi-Fi.',
        Colors.red,
      );
    } else if (!isOffline && _wasOffline) {
      _wasOffline = false;
      _mostrarAlertaConexion(
        '¡Conexión restablecida!',
        'Te has vuelto a conectar a internet.',
        Colors.green,
      );
    }
  }

  // Prueba real de salida a internet (Falla si no hay datos aunque el switch esté encendido)
  Future<bool> _verificarInternetReal() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false; // No hay salida real a internet (sin saldo / sin megas)
    }
  }

  void _mostrarAlertaConexion(String titulo, String mensaje, Color colorFondo) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(mensaje, style: const TextStyle(fontSize: 13)),
            ],
          ),
          backgroundColor: colorFondo,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void dispose() {
    _subscription.cancel();
  }
}
