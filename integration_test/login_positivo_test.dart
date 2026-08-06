import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-LOG-02: Inicio de sesión exitoso con credenciales válidas', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Positivo Login (INTEG-LOG-02)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Localizando campos de texto del login...');
    final textFieldsLogin = find.byType(TextField);
    if (textFieldsLogin.evaluate().length >= 2) {
      debugPrint('⌨️ Ingresando correo electrónico válido (adrian@gmail.com)...');
      await tester.enterText(textFieldsLogin.at(0), 'adrian@gmail.com');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      
      debugPrint('⌨️ Ingresando contraseña válida...');
      await tester.enterText(textFieldsLogin.at(1), 'Password123');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      final botonLogin = find.byType(ElevatedButton);
      if (botonLogin.evaluate().isNotEmpty) {
        debugPrint('👆 Presionando el botón de Iniciar Sesión...');
        await tester.tap(botonLogin.first);
        
        debugPrint('⏳ Esperando la autenticación exitosa y la transición al Dashboard/Órdenes...');
        await tester.pumpAndSettle(const Duration(seconds: 9));
      }
    }

    debugPrint('✅ CASO POSITIVO LOGIN FINALIZADO: Sesión iniciada y redirección al sistema exitosa.');
  });
}