import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/firebase/api_client.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../data/models/branch.dart';
import '../branch_detail/branch_detail_screen.dart';
import '../branch_detail/providers/reservation_provider.dart';
import '../checkin/widgets/checkin_sheet.dart';
import '../home/providers/branch_providers.dart';
import '../payments/checkout_screen.dart';
import '../shell/bottom_nav_provider.dart';
import 'support_actions.dart';

/// Pantalla de chat de soporte — el socio puede enviar consultas y recibir
/// respuestas del agente IA (con acciones ejecutables 1-tap) o del staff
/// de recepción en tiempo real.
class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key, this.initialContext});

  /// Contexto opcional desde el que se abrió el chat (p. ej. una sede o
  /// la pantalla de pagos) para dar contexto automático al agente IA.
  final SupportContext? initialContext;

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  String? _conversationId;
  List<_Message> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _runningAction = false;
  String _aiMode = 'human';
  bool _escalated = false;
  bool _aiTyping = false;
  StreamSubscription? _messagesSub;
  StreamSubscription? _convSub;

  static const _defaultPrompts = [
    '¿Cuándo vence mi membresía?',
    '¿Cuál es el mejor horario hoy?',
    '¿Cómo reservo una clase?',
    'Ver mis puntos y premios',
  ];

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _messagesSub?.cancel();
    _convSub?.cancel();
    super.dispose();
  }

  /// Busca la conversación abierta si existe — NO la crea. La conversación
  /// nace solo cuando el socio envía su primer mensaje (así abrir la
  /// pantalla o el badge de notificaciones no genera tickets vacíos).
  Future<void> _initConversation() async {
    try {
      final response = await ApiClient.get('/api/support/my-conversation');
      final id = response['id'] as String?;

      if (id != null) {
        _conversationId = id;
        _listenMessages(id);
        // Marcar mensajes del staff como leídos
        unawaited(ApiClient.get('/api/support/$id/messages'));
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar el chat: $e')),
        );
      }
    }
  }

  void _listenMessages(String conversationId) {
    _convSub?.cancel();
    _convSub = FirebaseFirestore.instance
        .collection('conversations')
        .doc(conversationId)
        .snapshots()
        .listen((doc) {
      if (!mounted || !doc.exists) return;
      final data = doc.data();
      final processingAt = data?['ai_processing_at'] as Timestamp?;
      final isTypingNow = processingAt != null &&
          DateTime.now().difference(processingAt.toDate()).inSeconds.abs() < 25;
      setState(() {
        _aiMode = (data?['ai_mode'] as String?) ?? 'human';
        _escalated = data?['escalated'] == true;
        _aiTyping = isTypingNow;
      });
      if (isTypingNow) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });

    _messagesSub?.cancel();
    _messagesSub = FirebaseFirestore.instance
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('created_at', descending: false)
        .snapshots()
        .listen((snap) {
      setState(() {
        _messages = snap.docs.map((d) {
          final data = d.data();
          return _Message(
            id: d.id,
            sender: data['sender'] as String? ?? 'member',
            senderName: data['sender_name'] as String? ?? '',
            text: data['text'] as String? ?? '',
            createdAt: (data['created_at'] as Timestamp?)?.toDate() ??
                DateTime.now(),
            senderType: data['sender_type'] as String?,
            actions: SupportAction.parseList(data['actions']),
          );
        }).toList();
      });

      // Scroll al final
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    });
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = (presetText ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    if (presetText == null) _controller.clear();

    try {
      // Primer mensaje → crea la conversación y conecta el listener.
      if (_conversationId == null) {
        final res = await ApiClient.post('/api/support/conversations', {
          if (widget.initialContext != null)
            'context': widget.initialContext!.toJson(),
        });
        _conversationId = res['id'] as String?;
        if (_conversationId != null) _listenMessages(_conversationId!);
      }
      await ApiClient.post(
        '/api/support/$_conversationId/messages',
        {
          'text': text,
          if (widget.initialContext != null)
            'context': widget.initialContext!.toJson(),
        },
      );
    } catch (e) {
      // Staff resolvió/borró la conversación — el próximo envío crea una.
      if (e is ApiException && e.statusCode == 404) {
        _conversationId = null;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al enviar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Ejecuta una acción 1-tap sugerida por el agente IA.
  Future<void> _handleAction(SupportAction action) async {
    if (_runningAction) return;
    AppHaptics.medium();

    switch (action.type) {
      case 'open_qr':
        await CheckInSheet.show(context);
        return;

      case 'open_payments':
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MembershipCheckoutScreen()),
        );
        return;

      case 'open_explore':
        ref.read(bottomNavIndexProvider.notifier).go(1);
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;

      case 'open_allies':
        ref.read(bottomNavIndexProvider.notifier).go(2);
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;

      case 'open_promos':
        ref.read(bottomNavIndexProvider.notifier).go(3);
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;

      case 'open_rewards':
        ref.read(bottomNavIndexProvider.notifier).go(4);
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;

      case 'open_branch':
        final branchId = action.payload['branchId']?.toString();
        final branches = ref.read(branchesProvider).value ?? const <Branch>[];
        final target = branchId != null
            ? branches.where((b) => b.id == branchId).firstOrNull
            : null;
        if (target != null) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BranchDetailScreen(branch: target),
            ),
          );
        } else {
          ref.read(bottomNavIndexProvider.notifier).go(1);
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        return;

      case 'book_class':
      case 'cancel_class':
        final classId = action.payload['classId']?.toString() ?? '';
        final branchId = action.payload['branchId']?.toString() ?? '';
        final date = action.payload['date']?.toString() ?? '';
        if (classId.isEmpty || branchId.isEmpty || date.isEmpty) {
          ref.read(bottomNavIndexProvider.notifier).go(1);
          Navigator.of(context).popUntil((route) => route.isFirst);
          return;
        }
        setState(() => _runningAction = true);
        try {
          await ref.read(reservedClassesProvider.notifier).toggle(
                classId,
                branchId: branchId,
                date: date,
              );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                action.type == 'book_class'
                    ? 'Reserva confirmada'
                    : 'Reserva cancelada',
              ),
            ),
          );
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo completar la acción de reserva'),
            ),
          );
        } finally {
          if (mounted) setState(() => _runningAction = false);
        }
        return;
    }
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final onAccent = brand.readableOn(brand.accent);
    final prompts = (widget.initialContext?.suggestedPrompts.isNotEmpty ?? false)
        ? widget.initialContext!.suggestedPrompts
        : _defaultPrompts;

    return Scaffold(
      backgroundColor: brand.surface,
      appBar: AppBar(
        backgroundColor: brand.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: brand.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Ayuda y soporte',
          style: TextStyle(
            color: brand.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          const AmbientTopGlow(),
          _loading
              ? Center(
                  child: CircularProgressIndicator(color: brand.accent),
                )
              : Column(
                  children: [
                    if (_aiMode == 'auto')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: brand.accent.withValues(alpha: 0.08),
                          border: Border(
                            bottom: BorderSide(
                              color: brand.accent.withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.smart_toy_outlined,
                              size: 15,
                              color: brand.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Atención inmediata · Asistente IA',
                                style: TextStyle(
                                  color: brand.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            PressableScale(
                              onTap: _sending
                                  ? null
                                  : () => _sendMessage(
                                        'Quiero hablar con una persona de recepción',
                                      ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: brand.accent.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  'Hablar con recepción',
                                  style: TextStyle(
                                    color: brand.accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_escalated)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: brand.surface,
                          border: Border(
                            bottom: BorderSide(color: brand.cardBorder),
                          ),
                        ),
                        child: Text(
                          'Tu consulta fue canalizada con nuestro equipo de recepción.',
                          style: TextStyle(
                            color: brand.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    // Contexto automático cuando viene de una sede o pagos
                    if (widget.initialContext != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: brand.surface.withValues(alpha: 0.85),
                          border: Border(
                            bottom: BorderSide(color: brand.cardBorder),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: brand.accent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Contexto activo: ${widget.initialContext!.label}',
                                style: TextStyle(
                                  color: brand.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Mensajes
                    Expanded(
                      child: _messages.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: brand.accent.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: brand.accent.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.smart_toy_outlined,
                                        size: 28,
                                        color: brand.accent,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      '¿En qué podemos ayudarte?',
                                      style: TextStyle(
                                        color: brand.textPrimary,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Nuestro asistente IA responde al instante y puede llevarte directo a tus reservas, QR o membresía.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: brand.textSecondary,
                                        fontSize: 13.5,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        for (final prompt in prompts)
                                          PressableScale(
                                            onTap: _sending
                                                ? null
                                                : () => _sendMessage(prompt),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 13,
                                                vertical: 9,
                                              ),
                                              decoration: BoxDecoration(
                                                color: brand.surface,
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                                border: Border.all(
                                                  color: brand.accent
                                                      .withValues(alpha: 0.32),
                                                ),
                                              ),
                                              child: Text(
                                                prompt,
                                                style: TextStyle(
                                                  color: brand.textPrimary,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount:
                                  _messages.length + (_aiTyping ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (_aiTyping && index == _messages.length) {
                                  return Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: brand.surface.withValues(
                                          alpha: 0.6,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: brand.accent.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: const _TypingDotsIndicator(),
                                    ),
                                  );
                                }
                                final msg = _messages[index];
                                final isMe = msg.sender == 'member';
                                final isBot = msg.sender == 'ai' ||
                                    msg.senderType == 'bot';
                                final resolvedActions = isBot
                                    ? (msg.actions.isNotEmpty
                                        ? msg.actions
                                        : SupportAction.inferFromText(msg.text))
                                    : const <SupportAction>[];

                                return Align(
                                  alignment: isMe
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment: isMe
                                        ? CrossAxisAlignment.end
                                        : CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        constraints: BoxConstraints(
                                          maxWidth: MediaQuery.of(context)
                                                  .size
                                                  .width *
                                              0.78,
                                        ),
                                        margin: EdgeInsets.only(
                                          bottom: resolvedActions.isEmpty
                                              ? 8
                                              : 6,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isBot
                                              ? brand.surface.withValues(
                                                  alpha: 0.85,
                                                )
                                              : isMe
                                                  ? brand.accent
                                                  : brand.surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: isMe
                                              ? null
                                              : Border.all(
                                                  color: isBot
                                                      ? brand.accent.withValues(
                                                          alpha: 0.32,
                                                        )
                                                      : brand.cardBorder,
                                                ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (isBot)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 4,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.smart_toy_outlined,
                                                      size: 12,
                                                      color: brand.accent,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      msg.senderName.isNotEmpty
                                                          ? msg.senderName
                                                          : 'Asistente IA',
                                                      style: TextStyle(
                                                        color: brand.accent,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            Text(
                                              msg.text,
                                              style: TextStyle(
                                                color: isMe
                                                    ? onAccent
                                                    : brand.textPrimary,
                                                fontSize: 15,
                                                fontWeight: isMe
                                                    ? FontWeight.w500
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatTime(msg.createdAt),
                                              style: TextStyle(
                                                color: isMe
                                                    ? onAccent.withValues(
                                                        alpha: 0.7,
                                                      )
                                                    : brand.textSecondary,
                                                fontSize: 10,
                                                fontWeight: isMe
                                                    ? FontWeight.w500
                                                    : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (resolvedActions.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              for (final action
                                                  in resolvedActions)
                                                _ActionPill(
                                                  action: action,
                                                  busy: _runningAction,
                                                  onTap: () =>
                                                      _handleAction(action),
                                                ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),

                    // Input
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        12 + MediaQuery.of(context).padding.bottom,
                      ),
                      decoration: BoxDecoration(
                        color: brand.surface,
                        border: Border(
                          top: BorderSide(color: brand.cardBorder),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              style: TextStyle(color: brand.textPrimary),
                              decoration: InputDecoration(
                                hintText: 'Escribe un mensaje...',
                                hintStyle: TextStyle(
                                  color: brand.textSecondary,
                                ),
                                filled: true,
                                fillColor: brand.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressableScale(
                            onTap: _sending ? null : _sendMessage,
                            pressedScale: 0.9,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: brand.accent,
                                shape: BoxShape.circle,
                              ),
                              child: _sending
                                  ? Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: onAccent,
                                      ),
                                    )
                                  : Icon(
                                      Icons.send,
                                      color: onAccent,
                                      size: 20,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.action,
    required this.busy,
    required this.onTap,
  });

  final SupportAction action;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return PressableScale(
      onTap: busy ? null : onTap,
      pressedScale: 0.94,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            brand.accent.withValues(alpha: 0.14),
            brand.surface,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: brand.accent.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(action.icon, size: 15, color: brand.accent),
            const SizedBox(width: 6),
            Text(
              action.label,
              style: TextStyle(
                color: brand.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 15,
              color: brand.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingDotsIndicator extends StatefulWidget {
  const _TypingDotsIndicator();

  @override
  State<_TypingDotsIndicator> createState() => _TypingDotsIndicatorState();
}

class _TypingDotsIndicatorState extends State<_TypingDotsIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.smart_toy_outlined, size: 13, color: brand.accent),
            const SizedBox(width: 8),
            ...List.generate(3, (i) {
              final phase = ((_anim.value * 3) - i).clamp(0.0, 1.0);
              final opacity =
                  0.3 + 0.7 * (1.0 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
              return Container(
                width: 6,
                height: 6,
                margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                decoration: BoxDecoration(
                  color: brand.accent.withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _Message {
  final String id;
  final String sender;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final String? senderType; // 'bot' | 'staff' | 'member'
  final List<SupportAction> actions;

  _Message({
    required this.id,
    required this.sender,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.senderType,
    this.actions = const [],
  });
}
