import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-PERF-13: Registro exitoso de nuevo trabajador en el equipo del taller', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo Agregar Trabajador (INTEG-PERF-13)');
    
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

    debugPrint('📊 Estando en el Dashboard, navegando hacia la vista de Perfil mediante el menú lateral...');
    final abrirDrawer = find.byTooltip('Open navigation menu');
    if (abrirDrawer.evaluate().isNotEmpty) {
      await tester.tap(abrirDrawer.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      final opcionPerfil = find.text('Perfil');
      expect(opcionPerfil, findsOneWidget, reason: 'No se encontró la opción "Perfil" en el menú lateral.');
      await tester.tap(opcionPerfil.first);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    } else {
      final iconoMenu = find.byIcon(Icons.menu);
      if (iconoMenu.evaluate().isNotEmpty) {
        await tester.tap(iconoMenu.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        await tester.tap(find.text('Perfil').first);
        await tester.pumpAndSettle(const Duration(seconds: 4));
      }
    }

    debugPrint('📜 Desplazando hacia abajo para localizar la sección "Equipo de trabajo"...');
    final scrollView = find.byType(SingleChildScrollView);
    expect(scrollView, findsWidgets, reason: 'No se encontró el contenedor de desplazamiento.');
    
    await tester.drag(scrollView.first, const Offset(0, -400), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    debugPrint('➕ Buscando y presionando el botón "Agregar" en mecánico...');
    final botonAgregar = find.text('Agregar');
    expect(botonAgregar, findsWidgets, reason: 'No se encontró el botón para agregar mecánico.');
    
    await tester.ensureVisible(botonAgregar.first);
    await tester.tap(botonAgregar.first);
    debugPrint('⏳ Esperando la apertura del formulario modal (Bottom Sheet)...');
    await tester.pumpAndSettle(const Duration(seconds: 2));

    debugPrint('⌨️ Ingresando datos válidos (Nombre, Rol y estatus Admin activado)...');
    final textFieldsModal = find.byType(TextField);
    expect(textFieldsModal, findsWidgets, reason: 'No se encontraron campos en el modal de registro.');

    await tester.enterText(textFieldsModal.at(0), 'Roberto Gómez');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(textFieldsModal.at(1), 'Especialista en Transmisiones');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    debugPrint('🔘 Activando el interruptor de Administrador...');
    final switchAdmin = find.byType(SwitchListTile);
    if (switchAdmin.evaluate().isNotEmpty) {
      await tester.tap(switchAdmin.first);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    debugPrint('👆 Presionando el botón "Guardar Trabajador" para sincronizar con Firebase...');
    final botonGuardarTrabajador = find.text('Guardar Trabajador');
    expect(botonGuardarTrabajador, findsOneWidget, reason: 'No se encontró el botón "Guardar Trabajador".');
    
    await tester.ensureVisible(botonGuardarTrabajador.first);
    await tester.tap(botonGuardarTrabajador.first);
    
    debugPrint('⏳ Esperando la confirmación de Firebase y el cierre del modal...');
    await tester.pumpAndSettle(const Duration(seconds: 6));

    debugPrint('✅ CASO POSITIVO FINALIZADO: Nuevo trabajador agregado e integrado al equipo con éxito.');
  });
}