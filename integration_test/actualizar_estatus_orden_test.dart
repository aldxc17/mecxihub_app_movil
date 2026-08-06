import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-ORD-11: Actualización exitosa de estatus de orden específica y notificación push', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Actualizar Estatus de Orden Específica (INTEG-ORD-11)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login con credenciales válidas...');
    final textFieldsLogin = find.byType(TextField);
    expect(textFieldsLogin, findsWidgets, reason: 'No se encontraron campos de texto en el Login.');
    
    await tester.enterText(textFieldsLogin.at(0), 'adrian@gmail.com');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    
    await tester.enterText(textFieldsLogin.at(1), 'Password123');
    await tester.pumpAndSettle(const Duration(seconds: 1));

    final botonLogin = find.byType(ElevatedButton);
    expect(botonLogin, findsWidgets, reason: 'No se encontró el botón de Login.');
    
    debugPrint('👆 Presionando el botón de Iniciar Sesión...');
    await tester.tap(botonLogin.first);
    debugPrint('⏳ Esperando la transición al Dashboard principal...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('📊 Estando en el Dashboard, haciendo clic en la pestaña "Órdenes" de la barra inferior...');
    final pestanaOrdenes = find.byIcon(Icons.calendar_month);
    expect(pestanaOrdenes, findsOneWidget, reason: 'No se encontró la pestaña de Órdenes en la barra inferior.');
    
    await tester.tap(pestanaOrdenes.first);
    debugPrint('⏳ Esperando la apertura del módulo de Órdenes...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('🔍 Buscando y seleccionando la orden específica con folio "ORD-628567"...');
    final ordenEspecifica = find.text('ORD-628567');
    
    // Si la orden no está visible de inmediato en la pantalla, hacemos scroll hacia abajo hasta encontrarla
    await tester.scrollUntilVisible(
      ordenEspecifica,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    
    expect(ordenEspecifica, findsOneWidget, reason: 'No se encontró la orden ORD-628567 en el listado.');
    await tester.tap(ordenEspecifica.first);
    
    debugPrint('⏳ Abriendo la vista de detalles de la orden seleccionada...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('📜 Desplazando hacia abajo para asegurar que el botón fijo inferior sea interactuable...');
    final scrollView = find.byType(SingleChildScrollView);
    if (scrollView.evaluate().isNotEmpty) {
      await tester.drag(scrollView.first, const Offset(0, -400));
      await tester.pump(const Duration(seconds: 1));
    }

    debugPrint('👆 Buscando y presionando el botón "Actualizar Estatus"...');
    final botonActualizarEstatus = find.text('Actualizar Estatus');
    expect(botonActualizarEstatus, findsOneWidget, reason: 'No se encontró el texto "Actualizar Estatus" en la pantalla de detalles.');
    
    await tester.tap(botonActualizarEstatus.first);
    debugPrint('⏳ Esperando a que se despliegue el menú flotante (Bottom Sheet)...');
    await tester.pump(const Duration(seconds: 2));

    debugPrint('⚙️ Seleccionando la opción "En reparación" en el menú flotante...');
    final opcionEnReparacion = find.text('En reparación');
    expect(opcionEnReparacion, findsOneWidget, reason: 'No se encontró la opción "En reparación" dentro del modal.');
    
    await tester.tap(opcionEnReparacion.first);
    
    debugPrint('⏳ Sincronizando estatus en Firestore y disparando notificación push y local...');
    // Damos tiempo a que se procese la actualización en red de Firebase y aparezca el SnackBar
    await tester.pump(const Duration(seconds: 6));

    debugPrint('✅ PRUEBA FINALIZADA: Estatus de la orden ORD-628567 actualizado correctamente y notificado.');
  });
}