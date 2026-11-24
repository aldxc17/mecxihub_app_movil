import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

enum CampoComando {
  nombre,
  telefono,
  email,
  placas,
  kilometraje,
  marca,
  modelo,
  anio,
  color,
  falla,
  categoria,
  prioridad,
  entrega,
  estado,
  costo,
  anticipo,
  metodoPago,
}

class ComandoDetectado {
  final CampoComando campo;
  final String valor;

  ComandoDetectado({required this.campo, required this.valor});
}

class VoiceDictationService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _debeEstarEscuchando = false;

  Function(List<ComandoDetectado> comandos, String textoCompleto)?
  _onResultCallback;
  VoidCallback? _onListeningEndCallback;

  Future<bool> inicializar() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) return false;

    _isAvailable = await _speech.initialize(
      onError: (e) {
        debugPrint('Error SpeechToText: $e');
        if (_debeEstarEscuchando) {
          _reiniciarEscucha();
        }
      },
      onStatus: (status) {
        debugPrint('Estado SpeechToText: $status');
        if (status == 'notListening' && _debeEstarEscuchando) {
          _reiniciarEscucha();
        }
      },
    );
    return _isAvailable;
  }

  /// 🎙️ ESCUCHA CONTINUA INFINITA CON AUTO-REINICIO
  void escucharMulticampo({
    required Function(List<ComandoDetectado> comandos, String textoCompleto)
    onResult,
    required VoidCallback onListeningEnd,
  }) async {
    if (!_isAvailable) {
      final ok = await inicializar();
      if (!ok) return;
    }

    _debeEstarEscuchando = true;
    _onResultCallback = onResult;
    _onListeningEndCallback = onListeningEnd;

    _iniciarSesionEscucha();
  }

  void _iniciarSesionEscucha() {
    if (!_debeEstarEscuchando) return;

    // 🚀 USO DE SpeechListenOptions PARA ELIMINAR WARNINGS DE DEPRECATED
    _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: 'es_MX',
        listenMode: stt.ListenMode.dictation,
        pauseFor: const Duration(seconds: 10),
        partialResults: true,
      ),
      onResult: (result) {
        final texto = result.recognizedWords.toLowerCase().trim();
        final listaComandos = _extraerTodosLosComandos(texto);

        if (_onResultCallback != null) {
          _onResultCallback!(listaComandos, result.recognizedWords);
        }
      },
    );
  }

  Future<void> _reiniciarEscucha() async {
    if (!_debeEstarEscuchando) return;
    await Future.delayed(const Duration(milliseconds: 300));
    if (_debeEstarEscuchando && !_speech.isListening) {
      _iniciarSesionEscucha();
    }
  }

  /// 🛑 DETENER DICTADO MANUALMENTE
  void detener() {
    _debeEstarEscuchando = false;
    _speech.stop();
    if (_onListeningEndCallback != null) {
      _onListeningEndCallback!();
    }
  }

  /// 🧠 PARSER DE TEXTO COMPLETO
  List<ComandoDetectado> _extraerTodosLosComandos(String texto) {
    List<ComandoDetectado> resultados = [];

    final patron = RegExp(
      r'(nombre|cliente|teléfono|telefono|celular|correo|email|placas|placa|kilometraje|kilómetros|kilometros|km|marca|modelo|año|anio|color|falla|síntoma|sintoma|descripción|categoría|categoria|prioridad|entrega|fecha de entrega|estado|costo|precio|presupuesto|anticipo|adelanto|método de pago|metodo de pago|pago)',
      caseSensitive: false,
    );

    final matches = patron.allMatches(texto).toList();

    for (int i = 0; i < matches.length; i++) {
      final matchActual = matches[i];
      final etiqueta = matchActual.group(0)!.toLowerCase();

      final inicioSub = matchActual.end;
      final finSub = (i + 1 < matches.length)
          ? matches[i + 1].start
          : texto.length;

      String valor = texto.substring(inicioSub, finSub).trim();
      valor = valor.replaceAll(RegExp(r'[,.]+$'), '').trim();

      if (valor.isNotEmpty) {
        final campo = _mapearEtiquetaACampo(etiqueta);
        if (campo != null) {
          final valorFormateado = _formatearValor(campo, valor);
          resultados.add(
            ComandoDetectado(campo: campo, valor: valorFormateado),
          );
        }
      }
    }

    return resultados;
  }

  CampoComando? _mapearEtiquetaACampo(String etiqueta) {
    if (['nombre', 'cliente'].contains(etiqueta)) return CampoComando.nombre;
    if (['teléfono', 'telefono', 'celular'].contains(etiqueta))
      return CampoComando.telefono;
    if (['correo', 'email'].contains(etiqueta)) return CampoComando.email;
    if (['placas', 'placa'].contains(etiqueta)) return CampoComando.placas;
    if (['kilometraje', 'kilómetros', 'kilometros', 'km'].contains(etiqueta))
      return CampoComando.kilometraje;
    if (['marca'].contains(etiqueta)) return CampoComando.marca;
    if (['modelo'].contains(etiqueta)) return CampoComando.modelo;
    if (['año', 'anio'].contains(etiqueta)) return CampoComando.anio;
    if (['color'].contains(etiqueta)) return CampoComando.color;
    if (['falla', 'síntoma', 'sintoma', 'descripción'].contains(etiqueta))
      return CampoComando.falla;
    if (['categoría', 'categoria'].contains(etiqueta))
      return CampoComando.categoria;
    if (['prioridad'].contains(etiqueta)) return CampoComando.prioridad;
    if (['entrega', 'fecha de entrega'].contains(etiqueta))
      return CampoComando.entrega;
    if (['estado'].contains(etiqueta)) return CampoComando.estado;
    if (['costo', 'precio', 'presupuesto'].contains(etiqueta))
      return CampoComando.costo;
    if (['anticipo', 'adelanto'].contains(etiqueta))
      return CampoComando.anticipo;
    if (['método de pago', 'metodo de pago', 'pago'].contains(etiqueta))
      return CampoComando.metodoPago;
    return null;
  }

  String _formatearValor(CampoComando campo, String valor) {
    switch (campo) {
      case CampoComando.nombre:
      case CampoComando.falla:
      case CampoComando.marca:
      case CampoComando.modelo:
      case CampoComando.color:
      case CampoComando.categoria:
      case CampoComando.prioridad:
      case CampoComando.estado:
      case CampoComando.metodoPago:
      case CampoComando.entrega:
        return _capitalizar(valor);

      // 🧼 LIMPIEZA ESTRICTA DE NÚMEROS
      case CampoComando.kilometraje:
      case CampoComando.telefono:
      case CampoComando.costo:
      case CampoComando.anticipo:
      case CampoComando.anio:
        return valor
            .replaceAll('pesos', '')
            .replaceAll('km', '')
            .replaceAll(RegExp(r'[^0-9]'), '')
            .trim();

      case CampoComando.email:
        return valor
            .replaceAll(' arroba ', '@')
            .replaceAll(' arroba', '@')
            .replaceAll(' ', '')
            .toLowerCase();
      case CampoComando.placas:
        return valor.replaceAll(' ', '').toUpperCase();
    }
  }

  String _capitalizar(String texto) {
    if (texto.isEmpty) return texto;
    return texto
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  /// 🎯 BUSCADOR DE COINCIDENCIAS PARA LISTAS DESPLEGABLES (DROPDOWNS)
  static String? buscarCoincidencia(
    String valorDictado,
    List<String> opciones,
  ) {
    final limpio = valorDictado.toLowerCase().trim();
    for (var opcion in opciones) {
      if (opcion.toLowerCase() == limpio ||
          opcion.toLowerCase().contains(limpio) ||
          limpio.contains(opcion.toLowerCase())) {
        return opcion;
      }
    }
    return null;
  }
}
