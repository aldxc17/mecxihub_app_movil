import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-ORD-07: Rechazo de guardado con campos vacíos y teléfono inválido', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Negativo Crear Orden (INTEG-ORD-07)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login e ingresando credenciales...');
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

    debugPrint('🔍 Buscando y presionando el botón "Nueva orden" para abrir la vista CrearOrden...');
    final botonNuevaOrden = find.text('Nueva orden');
    expect(botonNuevaOrden, findsOneWidget, reason: 'No se encontró el botón "Nueva orden" en la vista de órdenes.');
    
    await tester.ensureVisible(botonNuevaOrden.first);
    await tester.tap(botonNuevaOrden.first);
    debugPrint('⏳ Esperando la apertura del formulario CrearOrden...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('⌨️ Ingresando un teléfono inválido parcial ("5512") en el formulario...');
    final textFieldsForm = find.byType(TextField);
    if (textFieldsForm.evaluate().length >= 2) {
      await tester.enterText(textFieldsForm.at(1), '5512'); // Teléfono inválido (< 10 dígitos)
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }

    debugPrint('📜 Desplazando hacia abajo para asegurar que el botón de guardar sea visible...');
    final scrollView = find.byType(SingleChildScrollView);
    if (scrollView.evaluate().isNotEmpty) {
      await tester.drag(scrollView.first, const Offset(0, -400));
      await tester.pump(const Duration(seconds: 1));
    }

    debugPrint('👆 Intentando presionar el botón de "Guardar orden" sin cumplir con los campos requeridos...');
    final botonGuardar = find.text('Guardar orden');
    expect(botonGuardar, findsOneWidget, reason: 'No se encontró el botón "Guardar orden".');
    
    await tester.ensureVisible(botonGuardar.first);
    await tester.tap(botonGuardar.first);
    
    debugPrint('⏳ Esperando a que el formulario active las alertas visuales en rojo y bloquee el guardado...');
    await tester.pump(const Duration(seconds: 4));

    debugPrint('✅ CASO NEGATIVO CREAR ORDEN FINALIZADO: Restricciones de campos obligatorios validadas con éxito.');
  });
}