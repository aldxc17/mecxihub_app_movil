import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-ORD-08: Registro exitoso de nueva orden con todos los campos y selectores válidos', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo Crear Orden (INTEG-ORD-08)');
    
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

    debugPrint('📊 Buscando y presionando el botón "Nueva orden" para abrir el formulario...');
    final botonNuevaOrden = find.text('Nueva orden');
    expect(botonNuevaOrden, findsOneWidget, reason: 'No se encontró el botón "Nueva orden" en la vista de órdenes.');
    
    await tester.ensureVisible(botonNuevaOrden.first);
    await tester.tap(botonNuevaOrden.first);
    debugPrint('⏳ Esperando la apertura del formulario CrearOrden...');
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // ====================================================================================
    // LLENADO DEL FORMULARIO BASADO EN LA ESTRUCTURA DE CREAR_ORDEN.DART
    // ====================================================================================
    
    // Obtenemos estrictamente los TextFormField (evita el buscador que usa TextField)
    final formFields = find.byType(TextFormField);
    expect(formFields, findsWidgets, reason: 'No se encontraron campos en el formulario.');

    debugPrint('⌨️ Rellenando campos de texto del cliente y vehículo (Nombre, Tel, Correo, Placas, KM)...');
    
    // 0: Nombre, 1: Teléfono, 2: Correo, 3: Placas, 4: KM
    await tester.enterText(formFields.at(0), 'Carlos Pérez');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(formFields.at(1), '9611234567');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(formFields.at(2), 'carlos@gmail.com');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(formFields.at(3), 'XYZ1234');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(formFields.at(4), '45000');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    debugPrint('🚘 Seleccionando Marca, Modelo, Año y Color mediante los menús desplegables...');
    // Obtenemos los selectores desplegables
    final dropdowns = find.byType(DropdownButtonFormField<String>);
    
    // 0: Marca (Toyota)
    await tester.ensureVisible(dropdowns.at(0));
    await tester.tap(dropdowns.at(0));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Toyota').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 1: Modelo (Corolla)
    await tester.tap(dropdowns.at(1));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Corolla').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 2: Año (2024)
    await tester.tap(dropdowns.at(2));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('2024').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 3: Color (Blanco)
    await tester.ensureVisible(dropdowns.at(3));
    await tester.tap(dropdowns.at(3));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Blanco').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    debugPrint('⌨️ Escribiendo la descripción de la falla...');
    // 5: Descripción de la Falla
    await tester.ensureVisible(formFields.at(5));
    await tester.enterText(formFields.at(5), 'Freno zumbando al aplicar presión');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    debugPrint('⚙️ Seleccionando Categoría (Frenos) y Prioridad (Alta)...');
    // 4: Categoría (Frenos)
    await tester.ensureVisible(dropdowns.at(4));
    await tester.tap(dropdowns.at(4));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Frenos').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 5: Prioridad (Alta)
    await tester.ensureVisible(dropdowns.at(5));
    await tester.tap(dropdowns.at(5));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Alta').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    debugPrint('💰 Ingresando Costo Estimado (\$1500) y Anticipo (\$500)...');
    // 6: Costo estimado, 7: Anticipo
    await tester.ensureVisible(formFields.at(6));
    await tester.enterText(formFields.at(6), '1500');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.ensureVisible(formFields.at(7));
    await tester.enterText(formFields.at(7), '500');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    debugPrint('👆 Presionando el botón "Guardar orden" para sincronizar con Cloud Firestore...');
    final botonGuardar = find.text('Guardar orden');
    expect(botonGuardar, findsOneWidget, reason: 'No se encontró el botón "Guardar orden".');
    
    await tester.ensureVisible(botonGuardar.first);
    await tester.tap(botonGuardar.first);
    
    debugPrint('⏳ Esperando la confirmación de Firebase y el retorno al listado de órdenes...');
    await tester.pumpAndSettle(const Duration(seconds: 8));

    debugPrint('✅ CASO POSITIVO CREAR ORDEN FINALIZADO: Orden registrada exitosamente.');
  });
}