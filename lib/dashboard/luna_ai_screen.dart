import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/backend_providers.dart';
import '../core/widgets/luna_chatbot_fab.dart';
import '../routing/app_routes.dart';

const _ink = Color(0xFF49364F);
const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);

class _ChatMessage {
  _ChatMessage({required this.isUser, required this.text});
  final bool isUser;
  final String text;
}

class LunaAiScreen extends ConsumerStatefulWidget {
  const LunaAiScreen({super.key});

  @override
  ConsumerState<LunaAiScreen> createState() => _LunaAiScreenState();
}

class _LunaAiScreenState extends ConsumerState<LunaAiScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatMessage> _messages = [];
  String? _sessionId;
  Map<String, dynamic>? _pendingQuestion;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _messages.add(_ChatMessage(
      isUser: false,
      text: "Hi, I'm Luna. Ask me about your cycle, symptoms, or wellbeing. "
          "I use your saved records and never diagnose.",
    ));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _input.text).trim();
    if (message.isEmpty || _loading) return;
    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: message));
      _loading = true;
    });
    _input.clear();
    _scrollToBottom();
    try {
      final api = ref.read(backendApiProvider);
      if (_sessionId == null) {
        final session = await api.createPeriodSupportSession();
        _sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
      }
      if (_pendingQuestion != null) {
        final qid = (_pendingQuestion!['id'] ?? '').toString();
        final response = await api.submitPeriodSupportAnswer(_sessionId!, qid, message);
        final reply = response['message']?.toString() ?? 'Thank you.';
        setState(() {
          _messages.add(_ChatMessage(isUser: false, text: reply));
          _pendingQuestion = null;
        });
      } else {
        final response = await api.sendPeriodSupportMessage(_sessionId!, message);
        final reply = response['message']?.toString() ?? 'I am here to help.';
        setState(() {
          _messages.add(_ChatMessage(isUser: false, text: reply));
          final fq = response['followUpQuestion'];
          if (fq is Map<String, dynamic>) {
            _pendingQuestion = fq;
            final prompt = fq['prompt']?.toString();
            if (prompt != null && prompt.isNotEmpty) {
              _messages.add(_ChatMessage(isUser: false, text: prompt));
            }
          }
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
      });
    } finally {
      setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Luna AI',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
        actions: [
          IconButton(
            tooltip: 'Period Support',
            icon: const Icon(Icons.water_drop_rounded),
            onPressed: () => context.push(AppRoutes.periodSupport),
          ),
          IconButton(
            tooltip: 'Sexual Support',
            icon: const Icon(Icons.shield_rounded),
            onPressed: () => context.push(AppRoutes.sexualSupport),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _messages.length + (_loading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const _TypingBubble();
                  }
                  final m = _messages[index];
                  return _Bubble(message: m);
                },
              ),
            ),
            if (_messages.length <= 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final q in const [
                      'My last period',
                      'Next period prediction',
                      'Cycle regularity',
                      'Period symptoms',
                    ])
                      ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 11)),
                        onPressed: () => _send(q),
                      ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(top: BorderSide(color: const Color(0xFFF0E7F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask Luna...',
                        filled: true,
                        fillColor: dark ? Colors.white10 : const Color(0xFFF8F3FA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : () => _send(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _rose,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(colors: [_rose, _plum])
              : const LinearGradient(colors: [Color(0xFFFFF7FB), Color(0xFFF3EFFA)]),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: _plum.withValues(alpha: .06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: isUser ? Colors.white : _ink,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EFFA),
          borderRadius: BorderRadius.circular(18),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = (_c.value * 2 * math.pi) - (i * math.pi / 3);
                final scale = 0.6 + 0.4 * (0.5 + 0.5 * math.sin(phase));
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _plum,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
