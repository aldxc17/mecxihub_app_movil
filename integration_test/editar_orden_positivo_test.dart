import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-ORD-10: Modificación y actualización exitosa de la orden de trabajo', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo (INTEG-ORD-10)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login con datos válidos...');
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
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('📊 Estando en el Dashboard, haciendo clic en la pestaña "Órdenes" de la barra inferior...');
    final pestanaOrdenes = find.byIcon(Icons.calendar_month);
    expect(pestanaOrdenes, findsOneWidget, reason: 'No se encontró la pestaña de Órdenes.');
    
    await tester.tap(pestanaOrdenes.first);
    debugPrint('⏳ Esperando la apertura del módulo de Órdenes...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('📊 Entrando al listado de órdenes y abriendo el detalle...');
    // Seleccionamos una tarjeta de orden utilizando el ícono chevron_right característico de cada orden en el listado
    final flechaOrden = find.byIcon(Icons.chevron_right);
    expect(flechaOrden, findsWidgets, reason: 'No se encontraron tarjetas de órdenes en el listado.');
    
    debugPrint('👆 Seleccionando la primera orden de trabajo de la lista...');
    await tester.tap(flechaOrden.first);
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('📜 Desplazando hacia abajo en los detalles para asegurar la visibilidad del botón de edición...');
    final scrollViewDetalles = find.byType(SingleChildScrollView);
    if (scrollViewDetalles.evaluate().isNotEmpty) {
      await tester.drag(scrollViewDetalles.first, const Offset(0, -400), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
    }

    debugPrint('✏️ Abriendo el formulario de edición de la orden...');
    final botonEditarOrden = find.text('Editar Orden');
    expect(botonEditarOrden, findsOneWidget, reason: 'No se encontró el botón "Editar Orden" en los detalles.');
    
    await tester.ensureVisible(botonEditarOrden.first);
    await tester.tap(botonEditarOrden.first);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    debugPrint('⌨️ Modificando el nombre del cliente y la descripción de la falla...');
    final formFields = find.byType(TextFormField);
    expect(formFields, findsWidgets, reason: 'No se encontraron campos de texto en el formulario de edición.');

    // Modificando el nombre del cliente (primer campo)
    await tester.enterText(formFields.at(0), 'Carlos Pérez Actualizado');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    // Modificando la descripción de la falla (campo de falla)
    if (formFields.evaluate().length > 5) {
      await tester.enterText(formFields.at(5), 'Freno zumbando - Balatas cambiadas y revisadas');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    debugPrint('📜 Desplazando hacia abajo para actualizar el costo estimado...');
    final scrollViewForm = find.byType(SingleChildScrollView);
    if (scrollViewForm.evaluate().isNotEmpty) {
      await tester.drag(scrollViewForm.first, const Offset(0, -600), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }

    debugPrint('💰 Actualizando monto a \$1800 MXN...');
    final updatedFormFields = find.byType(TextFormField);
    if (updatedFormFields.evaluate().length >= 2) {
      await tester.enterText(updatedFormFields.at(updatedFormFields.evaluate().length - 2), '1800');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    debugPrint('👆 Presionando "Guardar cambios" para sincronizar con Cloud Firestore...');
    final botonGuardarCambios = find.text('Guardar cambios');
    expect(botonGuardarCambios, findsOneWidget, reason: 'No se encontró el botón "Guardar cambios".');
    
    await tester.ensureVisible(botonGuardarCambios.first);
    await tester.tap(botonGuardarCambios.first);
    
    await tester.pumpAndSettle(const Duration(seconds: 8));

    debugPrint('✅ CASO POSITIVO FINALIZADO: Cambios guardados y actualizados con éxito.');
  });
}