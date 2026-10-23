import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:mecxihub_app_movil/services/ai_assistant_service.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class AsistenteIAView extends StatefulWidget {
  const AsistenteIAView({super.key});

  @override
  State<AsistenteIAView> createState() => _AsistenteIAViewState();
}

class _AsistenteIAViewState extends State<AsistenteIAView> {
  late final stt.SpeechToText _speech;
  final ImagePicker _imagePicker = ImagePicker();
  static final AiAssistantService _assistant = AiAssistantService();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final GlobalKey _messageFieldKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  final List<AiChatAttachment> _pendingAttachments = [];
  static final List<_ChatMessage> _messages = [
    _ChatMessage(
      text:
          'Hola, soy MecxiBot, tu asistente mecánico. Cuéntame qué síntomas presenta '
          'el vehículo y te ayudaré a explorar posibles causas y revisiones.',
      isUser: false,
    ),
  ];
  bool _isListening = false;
  bool _isSending = false;
  bool _hasReceivedChunk = false;
  bool _hasDraftText = false;

  bool get _hasPendingOrderAction => _messages.any(
    (message) => message.pendingAction != null && message.actionResult == null,
  );

  static const int _maxAttachmentCount = 5;
  static const int _maxAttachmentBytes = 14 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _textController.addListener(_handleDraftChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _handleDraftChanged() {
    final hasDraftText = _textController.text.trim().isNotEmpty;
    if (hasDraftText == _hasDraftText || !mounted) return;
    setState(() => _hasDraftText = hasDraftText);
  }

  @override
  void dispose() {
    _textController.removeListener(_handleDraftChanged);
    _textController.dispose();
    _inputFocusNode.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _listen() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (mounted && (status == 'notListening' || status == 'done')) {
          setState(() => _isListening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );

    if (!mounted) return;
    if (!available) {
      _showMessage('No fue posible iniciar el reconocimiento de voz.');
      return;
    }

    setState(() => _isListening = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: 'es_MX',
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _textController.text = result.recognizedWords;
          _textController.selection = TextSelection.collapsed(
            offset: _textController.text.length,
          );
        });
      },
    );
  }

  Future<void> _sendMessage() async {
    await _submitMessage();
  }

  Future<void> _retryFailedMessage(_ChatMessage failedMessage) async {
    if (_isSending || failedMessage.retryText == null) return;
    setState(() => _messages.remove(failedMessage));
    await _submitMessage(
      text: failedMessage.retryText,
      attachments: failedMessage.retryAttachments,
      addUserMessage: false,
    );
  }

  Future<void> _submitMessage({
    String? text,
    List<AiChatAttachment>? attachments,
    bool addUserMessage = true,
  }) async {
    final requestAttachments = List<AiChatAttachment>.of(
      attachments ?? _pendingAttachments,
    );
    final typedText = _textController.text.trim();
    final requestText =
        text ??
        (typedText.isNotEmpty
            ? typedText
            : requestAttachments.any((attachment) => attachment.isImage)
            ? 'Analiza la imagen adjunta y dime qué observas. No supongas detalles que no sean visibles.'
            : 'Analiza el documento adjunto y resume la información relevante.');
    if ((requestText.isEmpty && requestAttachments.isEmpty) || _isSending) {
      return;
    }

    if (_isListening && addUserMessage) {
      await _speech.stop();
    }
    if (addUserMessage) _textController.clear();
    setState(() {
      _isListening = false;
      _isSending = true;
      _hasReceivedChunk = false;
      if (addUserMessage) {
        _pendingAttachments.clear();
        _messages.add(
          _ChatMessage(
            text: requestText,
            isUser: true,
            attachments: requestAttachments,
          ),
        );
      }
    });
    _scrollToLatest();

    try {
      await for (final chunk in _assistant.sendMessageStream(
        requestText,
        attachments: requestAttachments,
      )) {
        if (!mounted) return;
        var fallbackActivated = false;
        setState(() {
          switch (chunk) {
            case AiAssistantText(:final text):
              if (!_hasReceivedChunk) {
                _messages.add(_ChatMessage(text: text, isUser: false));
                _hasReceivedChunk = true;
              } else {
                final lastMessage = _messages.last;
                _messages[_messages.length - 1] = _ChatMessage(
                  text: lastMessage.text + text,
                  isUser: false,
                );
              }
            case AiAssistantOrderAction(:final action):
              _messages.add(
                _ChatMessage(
                  text: 'Revisa la propuesta de orden antes de guardarla.',
                  isUser: false,
                  pendingAction: action,
                ),
              );
              _hasReceivedChunk = true;
            case AiAssistantFallbackActivated():
              if (_hasReceivedChunk &&
                  _messages.isNotEmpty &&
                  !_messages.last.isUser) {
                _messages.removeLast();
              }
              _hasReceivedChunk = false;
              fallbackActivated = true;
          }
        });
        if (fallbackActivated) {
          _showMessage('Se cambió el modelo de IA.');
        }
        _scrollToLatest();
      }
      if (!_hasReceivedChunk) {
        throw StateError('MecxiBot no devolvió una respuesta de texto.');
      }
    } on FirebaseAIException catch (error) {
      _showRequestError(
        error,
        retryText: requestText,
        retryAttachments: requestAttachments,
      );
    } on Exception catch (error) {
      _showRequestError(
        error,
        retryText: requestText,
        retryAttachments: requestAttachments,
      );
    } finally {
      if (mounted && _isSending) {
        setState(() => _isSending = false);
      }
      _scrollToLatest();
    }
  }

  void _showRequestError(
    Object error, {
    required String retryText,
    required List<AiChatAttachment> retryAttachments,
  }) {
    final failureCategory = _requestFailureCategory(error);
    if (kDebugMode) {
      debugPrint(
        '[MecxiBot] Falló la solicitud. '
        'modelo=${_assistant.activeModelName} '
        'categoría=$failureCategory tipo=${error.runtimeType}',
      );
      debugPrint('[MecxiBot] Detalle del proveedor: $error');
    }
    if (!mounted) return;
    if (_hasReceivedChunk &&
        _messages.isNotEmpty &&
        !_messages.last.isUser &&
        _messages.last.pendingAction == null &&
        !_messages.last.isError) {
      _messages.removeLast();
    }
    final errorMessage = switch (failureCategory) {
      'app_check' =>
        'No se pudo validar la app para usar MecxiBot. Verifica la configuración de App Check y vuelve a intentarlo.',
      'connection' =>
        'Conexión perdida. Revisa tu conexión e inténtalo de nuevo.',
      'quota' =>
        'Se alcanzó el límite de solicitudes de MecxiBot. Inténtalo más tarde.',
      _ => 'No se pudo completar la solicitud. Inténtalo de nuevo.',
    };
    setState(() {
      _messages.add(
        _ChatMessage(
          text: errorMessage,
          isUser: false,
          isError: true,
          retryText: retryText,
          retryAttachments: retryAttachments,
        ),
      );
      _isSending = false;
    });
  }

  String _requestFailureCategory(Object error) {
    final errorMessage = error is FirebaseAIException
        ? error.message
        : error.toString();
    final message = errorMessage.toLowerCase();
    if (message.contains('app attestation failed') ||
        message.contains('firebase_app_check') ||
        message.contains('app check')) {
      return 'app_check';
    }
    if (message.contains('socketexception') ||
        message.contains('clientexception') ||
        message.contains('connection abort') ||
        message.contains('connection reset') ||
        message.contains('connection refused') ||
        message.contains('connection closed') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable') ||
        message.contains('no address associated') ||
        message.contains('handshakeexception') ||
        message.contains('timed out') ||
        message.contains('timeout') ||
        message.contains('unavailable')) {
      return 'connection';
    }
    if (message.contains('quota') ||
        message.contains('resource_exhausted') ||
        message.contains('429') ||
        message.contains('rate limit') ||
        message.contains('too many requests')) {
      return 'quota';
    }
    return 'other';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showAttachmentMenu() async {
    final source = await showModalBottomSheet<_AttachmentSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Imagen de galería'),
              onTap: () => Navigator.pop(context, _AttachmentSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(context, _AttachmentSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Documento PDF'),
              onTap: () => Navigator.pop(context, _AttachmentSource.pdf),
            ),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;
    try {
      switch (source) {
        case _AttachmentSource.gallery:
          final files = await _imagePicker.pickMultiImage(
            imageQuality: 82,
            maxWidth: 1600,
            maxHeight: 1600,
            limit: 4,
          );
          final attachments = <AiChatAttachment>[];
          for (final file in files) {
            attachments.add(
              AiChatAttachment(
                name: file.name,
                mimeType: 'image/jpeg',
                bytes: await file.readAsBytes(),
              ),
            );
          }
          _addAttachments(attachments);
          break;
        case _AttachmentSource.camera:
          final file = await _imagePicker.pickImage(
            source: ImageSource.camera,
            imageQuality: 82,
            maxWidth: 1600,
            maxHeight: 1600,
          );
          if (file != null) {
            _addAttachments([
              AiChatAttachment(
                name: file.name,
                mimeType: 'image/jpeg',
                bytes: await file.readAsBytes(),
              ),
            ]);
          }
          break;
        case _AttachmentSource.pdf:
          final result = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['pdf'],
            withReadStream: true,
          );
          final file = result?.files.single;
          if (file != null) {
            if (file.size > _maxAttachmentBytes) {
              _showMessage('El documento PDF no puede superar 14 MB.');
              break;
            }
            final bytes = file.bytes ?? await _readStreamBytes(file.readStream);
            _addAttachments([
              AiChatAttachment(
                name: file.name,
                mimeType: 'application/pdf',
                bytes: bytes,
              ),
            ]);
          }
          break;
      }
    } on Exception catch (error) {
      debugPrint('Error al adjuntar archivo: $error');
      if (mounted) {
        _showMessage('No se pudo abrir el archivo seleccionado.');
      }
    }
  }

  void _addAttachments(List<AiChatAttachment> attachments) {
    if (attachments.isEmpty) return;
    final newCount = _pendingAttachments.length + attachments.length;
    final totalBytes = [
      ..._pendingAttachments,
      ...attachments,
    ].fold<int>(0, (sum, attachment) => sum + attachment.bytes.length);

    if (newCount > _maxAttachmentCount) {
      _showMessage(
        'Puedes adjuntar hasta $_maxAttachmentCount archivos por mensaje.',
      );
      return;
    }
    if (totalBytes > _maxAttachmentBytes) {
      _showMessage('El tamaño total de los archivos no puede superar 14 MB.');
      return;
    }

    setState(() => _pendingAttachments.addAll(attachments));
  }

  void _removeAttachment(AiChatAttachment attachment) {
    setState(() => _pendingAttachments.remove(attachment));
  }

  Future<Uint8List> _readStreamBytes(Stream<List<int>>? stream) async {
    if (stream == null) {
      throw StateError('No fue posible leer el documento seleccionado.');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const bgLight = Color(0xFFF4F7FA);
    const accentBlue = Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: bgLight,
      drawer: const CustomDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MecxiBot',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Orientación para diagnóstico mecánico',
                          style: TextStyle(color: Colors.black54, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    'assets/images/ai_bot.png',
                    width: 65,
                    height: 56,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount:
                    _messages.length +
                    (_isSending && !_hasReceivedChunk ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const _TypingIndicator();
                  }
                  return _MessageBubble(
                    message: _messages[index],
                    onConfirmAction: _confirmOrderAction,
                    onCancelAction: _cancelOrderAction,
                    onRetry: _retryFailedMessage,
                    isActionBusy: _isSending,
                  );
                },
              ),
            ),
            _buildChatInputArea(accentBlue),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 4),
    );
  }

  Widget _buildChatInputArea(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_pendingAttachments.isNotEmpty)
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: _pendingAttachments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final attachment = _pendingAttachments[index];
                    return _PendingAttachmentTile(
                      attachment: attachment,
                      onRemove: () => _removeAttachment(attachment),
                    );
                  },
                ),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              alignment: Alignment.bottomCenter,
              child: _hasDraftText
                  ? Column(
                      key: const ValueKey('expanded-composer'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildMessageField(accentBlue, maxLines: 5),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _buildAttachmentButton(),
                            const Spacer(),
                            _buildVoiceButton(),
                            const SizedBox(width: 8),
                            _buildSendButton(),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      key: const ValueKey('compact-composer'),
                      children: [
                        _buildAttachmentButton(),
                        Expanded(child: _buildMessageField(accentBlue)),
                        _buildVoiceButton(),
                        const SizedBox(width: 4),
                        _buildSendButton(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageField(Color accentBlue, {int maxLines = 1}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: maxLines == 1 ? 8 : 14,
        vertical: maxLines == 1 ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(28),
      ),
      child: TextField(
        key: _messageFieldKey,
        controller: _textController,
        focusNode: _inputFocusNode,
        readOnly: _hasPendingOrderAction,
        style: const TextStyle(fontSize: 15),
        minLines: 1,
        maxLines: maxLines,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        decoration: InputDecoration(
          hintText: _isListening
              ? 'Escuchando voz...'
              : 'Escribe un mensaje...',
          hintStyle: TextStyle(
            color: _isListening ? accentBlue : Colors.grey,
            fontSize: 14,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }

  Widget _buildAttachmentButton() {
    return IconButton(
      tooltip: 'Adjuntar imagen o documento',
      onPressed: _isSending || _hasPendingOrderAction
          ? null
          : _showAttachmentMenu,
      color: const Color(0xFF333333),
      icon: const Icon(Icons.add, size: 28),
    );
  }

  Widget _buildVoiceButton() {
    return IconButton(
      tooltip: _isListening ? 'Detener dictado' : 'Dictar mensaje',
      onPressed: _isSending || _hasPendingOrderAction ? null : _listen,
      color: _isListening ? Colors.red : const Color(0xFF333333),
      icon: Icon(_isListening ? Icons.mic : Icons.mic_none, size: 24),
    );
  }

  Widget _buildSendButton() {
    return IconButton(
      tooltip: 'Enviar mensaje',
      onPressed: _isSending || _hasPendingOrderAction ? null : _sendMessage,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFE5E5E5),
        foregroundColor: const Color(0xFF555555),
        minimumSize: const Size(48, 48),
        shape: const CircleBorder(),
      ),
      icon: _isSending
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Color(0xFF555555),
                strokeWidth: 2,
              ),
            )
          : const Icon(Icons.arrow_upward),
    );
  }

  Future<void> _confirmOrderAction(AiPendingOrderAction action) async {
    if (_isSending) return;
    setState(() => _isSending = true);
    try {
      final result = await _assistant.confirmOrderAction(action);
      final message = action.type == 'create_order_draft'
          ? 'La orden $result se creó correctamente.'
          : 'La orden $result se actualizó correctamente.';
      _assistant.resolveOrderAction(action, message: message);
      if (!mounted) return;
      _markOrderActionComplete(action, message);
    } on FirebaseException catch (error) {
      _reportOrderActionError(error);
    } on ArgumentError catch (error) {
      _reportOrderActionError(error);
    } on StateError catch (error) {
      _reportOrderActionError(error);
    } on Exception catch (error) {
      _reportOrderActionError(error);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _cancelOrderAction(AiPendingOrderAction action) async {
    if (_isSending) return;
    setState(() => _isSending = true);
    try {
      _assistant.resolveOrderAction(
        action,
        message: 'La propuesta fue cancelada por el usuario; no se guardó.',
      );
      if (mounted) {
        _markOrderActionComplete(action, 'Propuesta cancelada; no se guardó.');
      }
    } on StateError catch (error) {
      _reportOrderActionError(error);
    } on Exception catch (error) {
      _reportOrderActionError(error);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _markOrderActionComplete(
    AiPendingOrderAction action,
    String resultMessage,
  ) {
    final messageIndex = _messages.indexWhere(
      (message) => identical(message.pendingAction, action),
    );
    if (messageIndex == -1) return;
    setState(() {
      final message = _messages[messageIndex];
      _messages[messageIndex] = _ChatMessage(
        text: message.text,
        isUser: false,
        pendingAction: action,
        actionResult: resultMessage,
      );
    });
    _scrollToLatest();
  }

  void _reportOrderActionError(Object error) {
    debugPrint('Error al procesar propuesta de MecxiBot: $error');
    if (!mounted) return;
    final message = error is ArgumentError
        ? error.message.toString()
        : error is StateError
        ? error.message.toString()
        : 'No se pudo guardar la orden. Revisa tu conexión e inténtalo de nuevo.';
    setState(() {
      _messages.add(_ChatMessage(text: message, isUser: false, isError: true));
    });
    _scrollToLatest();
  }
}

enum _AttachmentSource { gallery, camera, pdf }

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
    this.attachments = const [],
    this.pendingAction,
    this.actionResult,
    this.retryText,
    this.retryAttachments = const [],
  });

  final String text;
  final bool isUser;
  final bool isError;
  final List<AiChatAttachment> attachments;
  final AiPendingOrderAction? pendingAction;
  final String? actionResult;
  final String? retryText;
  final List<AiChatAttachment> retryAttachments;
}

class _PendingAttachmentTile extends StatelessWidget {
  const _PendingAttachmentTile({
    required this.attachment,
    required this.onRemove,
  });

  final AiChatAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: attachment.isImage ? 72 : 180,
          height: 72,
          margin: const EdgeInsets.only(top: 4, right: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F7FA),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: attachment.isImage
              ? Image.memory(attachment.bytes, fit: BoxFit.cover)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 22, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          attachment.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            onTap: onRemove,
            child: const CircleAvatar(
              radius: 12,
              backgroundColor: Color(0xFF002244),
              child: Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onConfirmAction,
    required this.onCancelAction,
    required this.onRetry,
    required this.isActionBusy,
  });

  final _ChatMessage message;
  final Future<void> Function(AiPendingOrderAction) onConfirmAction;
  final Future<void> Function(AiPendingOrderAction) onCancelAction;
  final Future<void> Function(_ChatMessage) onRetry;
  final bool isActionBusy;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final color = isUser
        ? const Color(0xFF0066FF)
        : message.isError
        ? const Color(0xFFFFF1F0)
        : Colors.white;
    final textColor = isUser ? Colors.white : const Color(0xFF202124);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (!isUser)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
              ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isUser) ...[
              CircleAvatar(
                radius: 14,
                backgroundColor: message.isError
                    ? Colors.red.shade100
                    : const Color(0xFFE8F0FE),
                child: Icon(
                  message.isError ? Icons.error_outline : Icons.auto_awesome,
                  size: 16,
                  color: message.isError ? Colors.red : Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildContent(context, textColor),
                  if (message.pendingAction case final action?)
                    _OrderActionPreview(
                      action: action,
                      result: message.actionResult,
                      isBusy: isActionBusy,
                      onConfirm: () => onConfirmAction(action),
                      onCancel: () => onCancelAction(action),
                    ),
                  if (message.isError && message.retryText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton.icon(
                        onPressed: isActionBusy ? null : () => onRetry(message),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Reintentar'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF0066FF),
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.attachments.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: message.attachments.map((attachment) {
              if (attachment.isImage) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    attachment.bytes,
                    width: 180,
                    height: 140,
                    fit: BoxFit.cover,
                  ),
                );
              }
              return Chip(
                avatar: const Icon(Icons.picture_as_pdf, color: Colors.red),
                label: Text(attachment.name, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
          ),
        if (message.attachments.isNotEmpty && message.text.isNotEmpty)
          const SizedBox(height: 8),
        if (message.text.isNotEmpty)
          message.isUser || message.isError
              ? Text(
                  message.text,
                  style: TextStyle(fontSize: 15, color: textColor, height: 1.4),
                )
              : MarkdownBody(
                  data: message.text,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                      .copyWith(
                        p: TextStyle(
                          fontSize: 15,
                          color: textColor,
                          height: 1.4,
                        ),
                        h1: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        h2: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        h3: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        strong: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        listBullet: TextStyle(fontSize: 15, color: textColor),
                        code: TextStyle(
                          fontSize: 13,
                          color: textColor,
                          fontFamily: 'monospace',
                          backgroundColor: const Color(0xFFE9EDF2),
                        ),
                      ),
                ),
      ],
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text(
              'MecxiBot está escribiendo...',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderActionPreview extends StatelessWidget {
  const _OrderActionPreview({
    required this.action,
    required this.result,
    required this.isBusy,
    required this.onConfirm,
    required this.onCancel,
  });

  final AiPendingOrderAction action;
  final String? result;
  final bool isBusy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isCreate = action.type == 'create_order_draft';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD9E2EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCreate ? 'Nueva orden propuesta' : 'Cambios propuestos',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ..._summaryLines().map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line, style: const TextStyle(fontSize: 13)),
            ),
          ),
          if (result case final actionResult?) ...[
            const SizedBox(height: 8),
            Text(
              actionResult,
              style: TextStyle(
                color: actionResult.startsWith('Propuesta cancelada')
                    ? Colors.black54
                    : Colors.green.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (isBusy) ...[
            const SizedBox(height: 8),
            const Text(
              'Procesando propuesta...',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: isBusy ? null : onCancel,
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: isBusy ? null : onConfirm,
                  child: isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirmar y guardar'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<String> _summaryLines() {
    final values = action.arguments;
    if (action.type == 'create_order_draft') {
      final faults = values['faults'];
      return [
        'Cliente: ${values['client_name']} · ${values['client_phone']}',
        'Vehículo: ${values['make']} ${values['model']} ${values['year']}',
        'Placas: ${values['plates']} · Kilometraje: ${values['mileage']} km',
        if (faults is List)
          for (final rawFault in faults.whereType<Map>())
            'Falla: ${rawFault['description']} (${rawFault['category']})',
        'Presupuesto: \$${values['estimated_cost']} MXN · Anticipo: '
            '\$${values['advance']} MXN',
        if (values['delivery_date'] != null)
          'Entrega estimada: ${values['delivery_date']}',
      ];
    }

    final changes = _asMap(values['changes']);
    final vehicle = _asMap(changes['vehicle']);
    final dates = _asMap(changes['dates']);
    final budget = _asMap(changes['budget']);
    final faults = changes['faults'];
    return [
      'Folio: ${values['folio']}',
      if (vehicle.isNotEmpty)
        'Vehículo: ${vehicle.entries.map((entry) => '${_vehicleLabel(entry.key)}: ${entry.value}').join(', ')}',
      if (faults is List)
        for (final rawFault in faults.whereType<Map>())
          'Falla: ${rawFault['description']} (${rawFault['category']})',
      if (dates.isNotEmpty)
        'Fechas: ${dates.entries.map((entry) => '${_dateLabel(entry.key)}: ${entry.value}').join(', ')}',
      if (budget.isNotEmpty)
        'Presupuesto: ${budget.entries.map((entry) => '${_budgetLabel(entry.key)}: ${entry.value}').join(', ')}',
    ];
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return Map<String, Object?>.from(value);
    return const {};
  }

  String _vehicleLabel(String key) => switch (key) {
    'marca' => 'Marca',
    'modelo' => 'Modelo',
    'anio' => 'Año',
    'placas' => 'Placas',
    'kilometraje' => 'Kilometraje',
    'color' => 'Color',
    _ => key,
  };

  String _dateLabel(String key) => switch (key) {
    'entry_date' => 'Ingreso',
    'delivery_date' => 'Entrega',
    _ => key,
  };

  String _budgetLabel(String key) => switch (key) {
    'estimated_cost' => 'Costo estimado',
    'advance' => 'Anticipo',
    'payment_method' => 'Método de pago',
    _ => key,
  };
}
