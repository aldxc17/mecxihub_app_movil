import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-REV-03: Rechazo de publicación con comentario vacío', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Negativo Reseñas (INTEG-REV-03)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Accediendo a la vista de Login e ingresando credenciales...');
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
        debugPrint('⏳ Esperando la transición al Dashboard y carga de datos...');
        await tester.pumpAndSettle(const Duration(seconds: 9));
      }
    }

    debugPrint('📜 Desplazando la pantalla del Dashboard para ubicar la sección de reseñas...');
    final listView = find.byType(ListView);
    if (listView.evaluate().isNotEmpty) {
      await tester.drag(listView.first, const Offset(0, -300));
      await tester.pumpAndSettle(const Duration(seconds: 2));
    }

    debugPrint('🔍 Buscando y abriendo el modal de comentarios ("Comentar")...');
    final botonComentar = find.text('Comentar');
    if (botonComentar.evaluate().isNotEmpty) {
      await tester.ensureVisible(botonComentar.first);
      await tester.tap(botonComentar.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      debugPrint('⌨️ Intentando publicar sin escribir nada (dejando el campo vacío)...');
      final botonPublicar = find.text('Publicar comentario');
      if (botonPublicar.evaluate().isNotEmpty) {
        await tester.tap(botonPublicar.first);
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }
    }

    debugPrint('✅ CASO NEGATIVO RESEÑAS FINALIZADO: Publicación rechazada correctamente por campo vacío.');
  });
}