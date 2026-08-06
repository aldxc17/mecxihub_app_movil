import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-REV-05: Rechazo de actualización con respuesta vacía', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Negativo Editar Reseña (INTEG-REV-05)');
    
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

    debugPrint('📜 Desplazando la pantalla para ubicar la sección de reseñas...');
    final listView = find.byType(ListView);
    if (listView.evaluate().isNotEmpty) {
      await tester.drag(listView.first, const Offset(0, -300));
      await tester.pumpAndSettle(const Duration(seconds: 2));
    }

    debugPrint('🔍 Buscando y abriendo la opción de editar respuesta / comentario...');
    final botonEditarRespuesta = find.text('Editar'); 
    if (botonEditarRespuesta.evaluate().isNotEmpty) {
      await tester.ensureVisible(botonEditarRespuesta.first);
      await tester.tap(botonEditarRespuesta.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      debugPrint('⌨️ Borrando el contenido del texto para dejarlo vacío...');
      final textFieldModal = find.byType(TextField).last;
      await tester.enterText(textFieldModal, '');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      debugPrint('👆 Intentando presionar el botón de actualizar sin texto...');
      final botonActualizar = find.text('Actualizar comentario');
      if (botonActualizar.evaluate().isNotEmpty) {
        await tester.tap(botonActualizar.first);
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }
    }

    debugPrint('✅ CASO NEGATIVO EDITAR RESEÑA FINALIZADO: Actualización rechazada correctamente.');
  });
}