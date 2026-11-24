import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // --- INICIALIZAR FCM Y NOTIFICACIONES LOCALES ---
  static Future<void> initialize({String defaultTallerId = 'taller_01'}) async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _localNotifications.initialize(initializationSettings);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'mecxihub_channel',
      'Notificaciones MecXiHub',
      description: 'Canal de alertas y eventos del taller mecánico',
      importance: Importance.max,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        mostrarNotificacionPushLocal(
          titulo: notification.title ?? 'Notificación MecXiHub',
          descripcion: notification.body ?? '',
        );
      }
    });

    await suscribirATemaTaller(defaultTallerId);
  }

  // --- SUSCRIBIR AL TEMA DEL TALLER ---
  static Future<void> suscribirATemaTaller(String tallerId) async {
    try {
      await _messaging.subscribeToTopic('taller_$tallerId');
    } catch (_) {}
  }

  // --- NOTIFICAR ORDEN NUEVA ---
  static Future<void> notificarOrdenNueva({
    required String tallerId,
    required String folio,
    required String marca,
    required String modelo,
    required String clienteNombre,
  }) async {
    final String vehiculoInfo = '$marca $modelo'.trim();
    final String descripcion =
        'Se creó la orden #$folio para $vehiculoInfo (Cliente: $clienteNombre).';

    await registrarNotificacion(
      tallerId: tallerId,
      titulo: 'Nueva orden de trabajo',
      descripcion: descripcion,
      tipo: 'orden_nueva',
      tag: 'Órdenes',
    );
  }

  // --- NOTIFICAR CAMBIO DE ESTADO ---
  static Future<void> notificarEstadoCambiado({
    required String tallerId,
    required String folio,
    required String marca,
    required String modelo,
    required String nuevoEstado,
  }) async {
    final String vehiculoInfo = '$marca $modelo'.trim();
    final String descripcion =
        'La orden #$folio ($vehiculoInfo) cambió su estatus a "$nuevoEstado".';

    await registrarNotificacion(
      tallerId: tallerId,
      titulo: 'Estatus actualizado',
      descripcion: descripcion,
      tipo: 'estado_actualizado',
      tag: 'Órdenes',
    );
  }

  // --- REGISTRO GENÉRICO EN FIRESTORE Y PUSH ---
  static Future<void> registrarNotificacion({
    required String tallerId,
    required String titulo,
    required String descripcion,
    required String tipo,
    required String tag,
    bool dispararPushLocal = true,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notificaciones').add({
        'taller_id': tallerId,
        'titulo': titulo,
        'descripcion': descripcion,
        'tipo': tipo,
        'tag': tag,
        'fecha': FieldValue.serverTimestamp(),
        'leido': false,
      });

      if (dispararPushLocal) {
        await mostrarNotificacionPushLocal(
          titulo: titulo,
          descripcion: descripcion,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error al registrar notificación: $e");
      }
    }
  }

  // --- MOSTRAR BANNER FLOTANTE LOCAL ---
  static Future<void> mostrarNotificacionPushLocal({
    required String titulo,
    required String descripcion,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'mecxihub_channel',
          'Notificaciones MecXiHub',
          channelDescription: 'Canal de alertas y eventos del taller mecánico',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          icon: '@mipmap/launcher_icon',
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      titulo,
      descripcion,
      platformDetails,
    );
  }
}
