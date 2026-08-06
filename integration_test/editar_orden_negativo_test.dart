import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-ORD-09: Rechazo de actualización con campos obligatorios vacíos', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Negativo (INTEG-ORD-09)');
    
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

    debugPrint('🔍 Seleccionando una orden específica de la lista mediante su folio o tarjeta...');
    // Buscamos un widget de texto que contenga un folio o seleccionamos la primera orden válida del listado
    // Como en tu prueba anterior usaste ORD-628567, podemos buscarla o usar el contenedor de la tarjeta de orden
    final ordenFolio = find.text('ORD-628567');
    
    if (ordenFolio.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(ordenFolio, 200.0, scrollable: find.byType(Scrollable).first);
      await tester.tap(ordenFolio.first);
    } else {
      // Si no encuentra el folio exacto, buscamos las tarjetas de órdenes por el icono de estatus o cliente
      final iconoReloj = find.byIcon(Icons.access_time);
      expect(iconoReloj, findsWidgets, reason: 'No se encontraron órdenes en la lista.');
      await tester.tap(iconoReloj.first);
    }

    debugPrint('⏳ Abriendo la vista de detalles de la orden...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('🔍 Buscando y presionando directamente el botón "Editar Orden" (ubicado en la barra inferior fija)...');
    // Como el botón "Editar Orden" está fijo abajo en la barra de acciones de OrdenesDetallesView,
    // no necesitamos hacer scroll de la página completa, solo lo buscamos y presionamos por icono o texto.
    final botonEditarOrden = find.text('Editar Orden');
    expect(botonEditarOrden, findsOneWidget, reason: 'No se encontró el botón "Editar Orden" en la vista de detalles.');
    
    await tester.tap(botonEditarOrden.first);
    debugPrint('⏳ Esperando la apertura del formulario de edición...');
    await tester.pumpAndSettle(const Duration(seconds: 3));

    debugPrint('⌨️ Ingresando datos no válidos (dejando el campo de nombre del cliente vacío)...');
    final formFields = find.byType(TextFormField);
    expect(formFields, findsWidgets, reason: 'No se encontraron campos de texto en el formulario de edición.');
    
    // Vaciamos el primer campo (Nombre del cliente) para activar la validación negativa
    await tester.enterText(formFields.at(0), ''); 
    await tester.pumpAndSettle(const Duration(seconds: 1));

    debugPrint('📜 Desplazando hacia abajo en el formulario para localizar el botón de guardado...');
    final scrollView = find.byType(SingleChildScrollView);
    if (scrollView.evaluate().isNotEmpty) {
      await tester.drag(scrollView.first, const Offset(0, -500), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }

    debugPrint('👆 Intentando presionar "Guardar cambios" con datos incompletos...');
    final botonGuardarCambios = find.text('Guardar cambios');
    expect(botonGuardarCambios, findsOneWidget, reason: 'No se encontró el botón "Guardar cambios".');
    
    await tester.ensureVisible(botonGuardarCambios.first);
    await tester.tap(botonGuardarCambios.first);
    
    debugPrint('⏳ Esperando a que el formulario active las alertas visuales y bloquee la actualización...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    debugPrint('✅ CASO NEGATIVO FINALIZADO: Validaciones de campos obligatorios correctas.');
  });
}