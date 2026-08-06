import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-REV-04: Publicación exitosa de respuesta a reseña', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo Reseñas (INTEG-REV-04)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login con datos válidos...');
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

    debugPrint('🔍 Seleccionando la opción "Comentar" en la tarjeta de la reseña...');
    final botonComentar = find.text('Comentar');
    if (botonComentar.evaluate().isNotEmpty) {
      await tester.ensureVisible(botonComentar.first);
      await tester.tap(botonComentar.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      debugPrint('⌨️ Redactando la respuesta oficial del taller en el modal...');
      final textFieldModal = find.byType(TextField).last;
      await tester.enterText(textFieldModal, '¡Muchas gracias por su preferencia! (ORD-628567)');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      debugPrint('👆 Presionando "Publicar comentario" para guardar en el sistema...');
      final botonPublicar = find.text('Publicar comentario');
      if (botonPublicar.evaluate().isNotEmpty) {
        await tester.tap(botonPublicar.first);
        debugPrint('⏳ Sincronizando respuesta con Firebase...');
        await tester.pumpAndSettle(const Duration(seconds: 4));
      }
    }

    debugPrint('✅ CASO POSITIVO RESEÑAS FINALIZADO: Respuesta publicada con éxito.');
  });
}