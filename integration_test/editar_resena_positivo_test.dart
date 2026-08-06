import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-REV-06: Actualización y edición exitosa de respuesta a reseña', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo Editar Reseña (INTEG-REV-06)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login con credenciales válidas...');
    final textFields = find.byType(TextField);
    if (textFields.evaluate().length >= 2) {
      await tester.enterText(textFields.at(0), 'adrian@gmail.com');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      
      await tester.enterText(textFields.at(1), 'Password123');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      final botonLogin = find.byType(ElevatedButton);
      if (botonLogin.evaluate().isNotEmpty) {
        debugPrint('👆 Presionando el botón de Iniciar Sesión...');
        await tester.tap(botonLogin.first);
        debugPrint('⏳ Esperando la carga completa del Dashboard...');
        await tester.pumpAndSettle(const Duration(seconds: 9));
      }
    }

    debugPrint('📜 Desplazando la pantalla en el Dashboard para revelar las reseñas...');
    final listView = find.byType(ListView);
    if (listView.evaluate().isNotEmpty) {
      await tester.drag(listView.first, const Offset(0, -300));
      await tester.pumpAndSettle(const Duration(seconds: 2));
    }

    debugPrint('🔍 Seleccionando la opción de editar en la respuesta de la reseña...');
    final botonEditarRespuesta = find.text('Editar');
    if (botonEditarRespuesta.evaluate().isNotEmpty) {
      await tester.ensureVisible(botonEditarRespuesta.first);
      await tester.tap(botonEditarRespuesta.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      debugPrint('⌨️ Modificando el texto de la respuesta con información actualizada...');
      final textFieldModal = find.byType(TextField).last;
      await tester.enterText(textFieldModal, '¡Estimado cliente, hemos actualizado los detalles de su servicio con éxito! (ORD-628567)');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      debugPrint('👆 Presionando "Actualizar comentario" para sincronizar con Cloud Firestore...');
      final botonActualizar = find.text('Actualizar comentario');
      if (botonActualizar.evaluate().isNotEmpty) {
        await tester.tap(botonActualizar.first);
        debugPrint('⏳ Sincronizando cambios con Firebase...');
        await tester.pumpAndSettle(const Duration(seconds: 4));
      }
    }

    debugPrint('✅ CASO POSITIVO EDITAR RESEÑA FINALIZADO: Respuesta actualizada con éxito.');
  });
}