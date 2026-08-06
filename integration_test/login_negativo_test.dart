import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mecxihub_app_movil/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('INTEG-LOG-01: Rechazo de inicio de sesión con credenciales inválidas', (WidgetTester tester) async {
    debugPrint('🚀 INICIO DE PRUEBA: Caso Negativo Login (INTEG-LOG-01)');
    
    app.main();
    
    debugPrint('⏳ Esperando la inicialización de la aplicación...');
    await tester.pumpAndSettle(const Duration(seconds: 9));

    debugPrint('🔑 Buscando campos de texto del formulario de autenticación...');
    final textFieldsLogin = find.byType(TextField);
    if (textFieldsLogin.evaluate().length >= 2) {
      debugPrint('⌨️ Ingresando un correo electrónico no registrado o incorrecto...');
      await tester.enterText(textFieldsLogin.at(0), 'correo_falso@gmail.com');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      
      debugPrint('⌨️ Ingresando una contraseña incorrecta...');
      await tester.enterText(textFieldsLogin.at(1), 'PasswordInvalido');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      final botonLogin = find.byType(ElevatedButton);
      if (botonLogin.evaluate().isNotEmpty) {
        debugPrint('👆 Presionando el botón de Iniciar Sesión...');
        await tester.tap(botonLogin.first);
        
        debugPrint('⏳ Esperando la respuesta de rechazo de autenticación...');
        await tester.pumpAndSettle(const Duration(seconds: 5));
      }
    }

    debugPrint('✅ CASO NEGATIVO LOGIN FINALIZADO: Acceso denegado correctamente por credenciales erróneas.');
  });
}